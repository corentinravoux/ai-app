import 'dart:async';
import 'dart:convert';

import 'package:ai_app/core/launch.dart';
import 'package:ai_app/core/pty.dart';
import 'package:ai_app/look/look.dart';
import 'package:ai_app/ui/terminal_tab.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xterm/xterm.dart';

class FakePty implements PtySession {
  final out = StreamController<Uint8List>();
  final exit = Completer<int>();
  final written = <String>[];
  bool killed = false;

  @override
  Stream<Uint8List> get output => out.stream;
  @override
  Future<int> get exitCode => exit.future;
  @override
  void write(Uint8List data) => written.add(utf8.decode(data));
  @override
  void resize(int rows, int cols) {}
  @override
  void kill() => killed = true;
}

const spec = LaunchSpec(executable: '/bin/pi', args: [], env: {}, cwd: '/w');

void main() {
  late FakePty pty;

  final zooms = <int>[];
  final opened = <String>[];

  Future<Terminal> pump(WidgetTester tester) async {
    pty = FakePty();
    zooms.clear();
    opened.clear();
    await tester.pumpWidget(
      MaterialApp(
        theme: lookTheme(Look.dark),
        // A sidebar on the left, as in the app: mouse reports must be
        // relative to the terminal, not the window.
        home: Scaffold(
          body: Row(
            children: [
              const SizedBox(width: 200),
              Expanded(
                child: TerminalTab(
                  spec: spec,
                  start: (_) => pty,
                  title: 'Pi · ALCF',
                  onZoom: zooms.add,
                  openUrl: opened.add,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return tester.widget<TerminalView>(find.byType(TerminalView)).terminal;
  }

  testWidgets('terminal tab shows exit code', (tester) async {
    final term = await pump(tester);
    pty.out.add(Uint8List.fromList(utf8.encode('hello')));
    await tester.pump();
    pty.exit.complete(3);
    await tester.pump();
    final text = term.buffer.getText();
    expect(text, contains('hello'));
    expect(text, contains('[process exited with code 3]'));
  });

  testWidgets('typing is forwarded', (tester) async {
    final term = await pump(tester);
    term.textInput('x');
    expect(pty.written, ['x']);
  });

  testWidgets('dispose kills the process', (tester) async {
    await pump(tester);
    await tester.pumpWidget(const SizedBox());
    expect(pty.killed, isTrue);
  });

  Future<void> chord(
    WidgetTester t,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyEvent(key);
    if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pump();
  }

  Future<void> write(WidgetTester t, String text) async {
    pty.out.add(Uint8List.fromList(utf8.encode(text)));
    await t.pump();
  }

  testWidgets('ctrl+shift+A then ctrl+shift+C copies, ctrl+shift+V pastes', (
    tester,
  ) async {
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clip = (call.arguments as Map)['text'] as String;
        }
        if (call.method == 'Clipboard.getData') return {'text': 'pasted'};
        return null;
      },
    );
    await pump(tester);
    await write(tester, 'copy\x1b[1Cme');
    await chord(tester, LogicalKeyboardKey.keyA, shift: true);
    await chord(tester, LogicalKeyboardKey.keyC, shift: true);
    expect(clip, contains('copy me'));
    expect(clip, isNot(contains('copyme')));
    await chord(tester, LogicalKeyboardKey.keyV, shift: true);
    expect(pty.written.join(), contains('pasted'));
  });

  testWidgets('ctrl+A goes to the agent, not select-all', (tester) async {
    await pump(tester);
    await chord(tester, LogicalKeyboardKey.keyA);
    expect(pty.written, ['\x01']);
  });

  testWidgets('ctrl+= / ctrl+- / ctrl+0 zoom', (tester) async {
    await pump(tester);
    await chord(tester, LogicalKeyboardKey.equal);
    await chord(tester, LogicalKeyboardKey.minus);
    await chord(tester, LogicalKeyboardKey.digit0);
    expect(zooms, [1, -1, 0]);
    expect(pty.written, isEmpty);
  });

  testWidgets('ctrl+shift+F searches the scrollback', (tester) async {
    await pump(tester);
    await write(tester, 'alpha\r\nbeta one\r\nbeta two\r\n');
    await chord(tester, LogicalKeyboardKey.keyF, shift: true);
    expect(find.byKey(const ValueKey('find-field')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('find-field')), 'beta');
    await tester.pump();
    expect(find.text('2 of 2'), findsOneWidget);
    final view = tester.widget<TerminalView>(find.byType(TerminalView));
    expect(view.controller!.highlights.length, 1);
    await tester.tap(find.byKey(const ValueKey('find-prev')));
    await tester.pump();
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('find-field')), 'zzz');
    await tester.pump();
    expect(find.text('No matches'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('find-close')));
    await tester.pump();
    expect(find.byKey(const ValueKey('find-field')), findsNothing);
    expect(view.controller!.highlights, isEmpty);
  });

  testWidgets('ctrl+click on a URL opens it', (tester) async {
    await pump(tester);
    await write(tester, 'docs: https://docs.alcf.anl.gov/x ok');
    final view = tester.widget<TerminalView>(find.byType(TerminalView));
    view.onTapUp!(
      TapUpDetails(kind: PointerDeviceKind.mouse),
      const CellOffset(12, 0),
    );
    expect(opened, isEmpty, reason: 'plain click does nothing');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    view.onTapUp!(
      TapUpDetails(kind: PointerDeviceKind.mouse),
      const CellOffset(12, 0),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(opened, ['https://docs.alcf.anl.gov/x']);
  });

  testWidgets('a mouse drag goes to an agent that tracks it; OSC 52 copies', (
    tester,
  ) async {
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clip = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await pump(tester);
    // OpenCode 2: alternate screen, any-motion tracking, SGR reports.
    await write(tester, '\x1b[?1049h\x1b[?1003h\x1b[?1006hHello there');
    pty.written.clear();
    final start =
        tester.getTopLeft(find.byType(TerminalView)) + const Offset(20, 15);
    final g = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
    for (var i = 1; i <= 6; i++) {
      await g.moveBy(const Offset(10, 10));
      await tester.pump();
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 500));
    final w = pty.written;
    expect(w.first, matches(RegExp(r'^\x1b\[<0;\d+;1M$')));
    expect(w.where((e) => e.startsWith('\x1b[<32;')), isNotEmpty);
    expect(w.last, matches(RegExp(r'^\x1b\[<0;\d+;\d+m$')));
    expect(
      w.where((e) => e.startsWith('\x1b[<0;') && e.endsWith('M')),
      hasLength(1),
    );
    // xterm drew no selection of its own: copy finds nothing.
    await chord(tester, LogicalKeyboardKey.keyC, shift: true);
    expect(clip, isNull);
    // The agent copies its own selection through OSC 52.
    await write(tester, '\x1b]52;c;${base64.encode(utf8.encode('Hello'))}\x07');
    expect(clip, 'Hello');
  });

  testWidgets('wheel, touchpad and hover reach the agent at the pointer cell', (
    tester,
  ) async {
    await pump(tester);
    await write(tester, '\x1b[?1049h\x1b[?1003h\x1b[?1006hHello there');
    pty.written.clear();
    // Cell (1, 1) in the protocol's 1-based coordinates.
    final at =
        tester.getTopLeft(find.byType(TerminalView)) + const Offset(20, 15);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(at));
    expect(pty.written, ['\x1b[<35;1;1M']);
    pty.written.clear();
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 60)));
    await tester.pump();
    expect(pty.written, isNotEmpty);
    expect(pty.written, everyElement('\x1b[<65;1;1M'));
    pty.written.clear();
    // Fingers moving down on a touchpad show older output: wheel up.
    final pad = TestPointer(2, PointerDeviceKind.trackpad);
    await tester.sendEventToBinding(pad.panZoomStart(at));
    await tester.sendEventToBinding(
      pad.panZoomUpdate(at, pan: const Offset(0, 60)),
    );
    await tester.sendEventToBinding(pad.panZoomEnd());
    await tester.pump();
    expect(pty.written, isNotEmpty);
    expect(pty.written, everyElement('\x1b[<64;1;1M'));
  });
}
