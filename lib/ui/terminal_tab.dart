import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xterm/xterm.dart';

import '../core/launch.dart';
import '../core/pty.dart';
import '../core/term_tools.dart';
import '../core/platform_paths.dart';
import '../look/look.dart';
import 'parts.dart';
import 'terminal_theme.dart';

/// Opens [url] in the default browser (named for its first, Linux-only
/// version; it now follows the platform).
void openWithXdg(String url) {
  final cmd = openUrlCommand(url, currentOs());
  Process.run(cmd.first, cmd.sublist(1)).ignore();
}

/// Copy, paste and select-all on Ctrl+Shift, like other Linux terminals, so
/// Ctrl+A / Ctrl+C / Ctrl+V still reach the agent.
final kTerminalShortcuts = <ShortcutActivator, Intent>{
  const SingleActivator(LogicalKeyboardKey.keyC, control: true, shift: true):
      const CopyTerminalTextIntent(),
  const SingleActivator(LogicalKeyboardKey.keyV, control: true, shift: true):
      const PasteTextIntent(SelectionChangedCause.keyboard),
  const SingleActivator(LogicalKeyboardKey.keyA, control: true, shift: true):
      const SelectAllTextIntent(SelectionChangedCause.keyboard),
};

/// Copy handled by the tab rather than xterm, whose copy drops the blank
/// cells full-screen UIs skip over (see [selectionText]).
class CopyTerminalTextIntent extends Intent {
  const CopyTerminalTextIntent();
}

/// One running agent: a pseudo-terminal process drawn by xterm.
/// The process lives as long as the widget; hidden tabs keep running
/// because the home page keeps them in an IndexedStack.
class TerminalTab extends StatefulWidget {
  const TerminalTab({
    super.key,
    required this.spec,
    required this.start,
    required this.title,
    this.onExit,
    this.fontSize = kTermFontSize,
    this.side = 14,
    this.onZoom,
    this.openUrl = openWithXdg,
  });

  final LaunchSpec spec;
  final PtyStarter start;
  final String title;
  final void Function(int code)? onExit;
  final double fontSize;

  /// Left of the terminal and of its search field.
  final double side;
  final void Function(int step)? onZoom;
  final void Function(String url) openUrl;

  @override
  State<TerminalTab> createState() => TerminalTabState();
}

class TerminalTabState extends State<TerminalTab>
    with AutomaticKeepAliveClientMixin {
  // The tab reports every mouse event to the agent itself (see "mouse
  // reporting" below), so xterm reports none: xterm 4.0.0 reports no drag
  // or hover motion, gives the wheel Shift+wheel codes, and places wheel
  // reports at the pointer's window position instead of its cell (off by
  // the sidebar and tab strip, so OpenCode scrolled the wrong panel).
  final terminal = Terminal(maxLines: 20000, mouseHandler: null);
  final _controller = TerminalController(
    pointerInputs: const PointerInputs.none(),
  );
  final _viewKey = GlobalKey<TerminalViewState>();
  final _scroll = ScrollController();
  final _termFocus = FocusNode();
  late final PtySession _session;
  StreamSubscription<String>? _sub;
  bool _exited = false;

  bool _finding = false;
  final _findCtrl = TextEditingController();
  List<TextHit> _hits = const [];
  int _hit = 0;
  TerminalHighlight? _highlight;

  /// Button id (0 left, 1 middle, 2 right) held down and reported to the
  /// agent, and the last cell a press or motion report named.
  int? _button;
  CellOffset? _lastCell;

  /// True while the agent takes wheel events (mouse modes 1000/1002/1003):
  /// the tab reports the wheel and touchpad, and xterm's own scrolling is off.
  bool _wheelToAgent = false;

  /// Scroll distance not yet sent as a whole line.
  double _wheelRest = 0;

  @override
  void initState() {
    super.initState();
    _session = widget.start(widget.spec);
    _sub = _session.output
        .cast<List<int>>()
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen(terminal.write);
    terminal.onOutput = (data) {
      if (!_exited) _session.write(utf8.encode(data));
    };
    terminal.onResize = (w, h, pw, ph) => _session.resize(h, w);
    terminal.onPrivateOSC = (code, args) {
      final text = osc52Text(code, args);
      if (text != null) Clipboard.setData(ClipboardData(text: text));
    };
    _controller.addListener(_dropSelection);
    terminal.addListener(_onTerminalChange);
    _session.exitCode.then((code) {
      _exited = true;
      if (!mounted) return;
      terminal.write('\r\n[process exited with code $code]\r\n');
      widget.onExit?.call(code);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    if (!_exited) _session.kill();
    _highlight?.dispose();
    _controller.dispose();
    _scroll.dispose();
    _termFocus.dispose();
    _findCtrl.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final kb = HardwareKeyboard.instance;
    if (!kb.isControlPressed) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (kb.isShiftPressed && k == LogicalKeyboardKey.keyF) {
      openFind();
      return KeyEventResult.handled;
    }
    final step = switch (k) {
      LogicalKeyboardKey.equal ||
      LogicalKeyboardKey.add ||
      LogicalKeyboardKey.numpadAdd => 1,
      LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract => -1,
      LogicalKeyboardKey.digit0 || LogicalKeyboardKey.numpad0 => 0,
      _ => null,
    };
    if (step == null || widget.onZoom == null) return KeyEventResult.ignored;
    widget.onZoom!(step);
    return KeyEventResult.handled;
  }

  // ---- mouse reporting ---------------------------------------------------

  void _report(String data) {
    if (!_exited) _session.write(utf8.encode(data));
  }

  /// Viewport cell under the global [position], or null before layout.
  CellOffset? _cellAt(Offset position) {
    final render = _viewKey.currentState?.renderTerminal;
    if (render == null) return null;
    final c = render.getCellOffset(render.globalToLocal(position));
    final top = terminal.buffer.height - terminal.viewHeight;
    return CellOffset(c.x, (c.y - top).clamp(0, terminal.viewHeight - 1));
  }

  void _onPointerDown(PointerDownEvent e) {
    // Shift+drag keeps xterm's own selection, as in other terminals.
    if (e.kind != PointerDeviceKind.mouse ||
        terminal.mouseMode == MouseMode.none ||
        HardwareKeyboard.instance.isShiftPressed) {
      return;
    }
    final id = switch (e.buttons) {
      kPrimaryMouseButton => 0,
      kMiddleMouseButton => 1,
      kSecondaryMouseButton => 2,
      _ => null,
    };
    final cell = _cellAt(e.position);
    if (id == null || cell == null) return;
    _button = id;
    _lastCell = cell;
    _report(mouseReport(id, cell, terminal.mouseReportMode));
  }

  void _onPointerMove(PointerMoveEvent e) {
    final id = _button;
    if (id == null || !tracksDrag(terminal.mouseMode)) return;
    final cell = _cellAt(e.position);
    if (cell == null || cell == _lastCell) return;
    _lastCell = cell;
    _report(mouseReport(id + 32, cell, terminal.mouseReportMode));
  }

  void _onPointerUp(PointerEvent e) {
    final id = _button;
    if (id == null) return;
    _button = null;
    final mode = terminal.mouseMode;
    if (mode == MouseMode.none || mode == MouseMode.clickOnly) return;
    final cell = _cellAt(e.position) ?? _lastCell!;
    _report(mouseReport(id, cell, terminal.mouseReportMode, release: true));
  }

  /// Motion with no button held, for agents that ask for every motion
  /// (mode 1003): code 35 is 32 (motion) + 3 (no button).
  void _onPointerHover(PointerHoverEvent e) {
    if (terminal.mouseMode != MouseMode.upDownScrollMove) return;
    final cell = _cellAt(e.position);
    if (cell == null || cell == _lastCell) return;
    _lastCell = cell;
    _report(mouseReport(35, cell, terminal.mouseReportMode));
  }

  /// Mouse wheel or touchpad scroll by [dy] pixels (> 0 toward newer
  /// output) at [position]: one wheel report per line, 64 up and 65 down, at
  /// the cell under the pointer. Without mouse tracking xterm scrolls as
  /// usual (scrollback, or arrow keys in the alternate screen).
  void _onWheel(double dy, Offset position) {
    final cell = _cellAt(position);
    if (!_wheelToAgent || cell == null) return;
    final lineHeight = _viewKey.currentState!.renderTerminal.lineHeight;
    _wheelRest += dy;
    final lines = _wheelRest ~/ lineHeight;
    _wheelRest -= lines * lineHeight;
    for (var i = 0; i < lines.abs(); i++) {
      _report(mouseReport(lines > 0 ? 65 : 64, cell, terminal.mouseReportMode));
    }
  }

  void _onTerminalChange() {
    final toAgent = terminal.mouseMode.reportScroll;
    if (toAgent == _wheelToAgent || !mounted) return;
    setState(() => _wheelToAgent = toAgent);
    // Reports name cells of the agent's screen (the buffer's last rows), and
    // the wheel no longer scrolls: bring a scrolled-back view down to it,
    // after the next layout so the scroll extent includes the new output.
    if (toAgent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  /// While the agent handles a drag, xterm must not select under it.
  void _dropSelection() {
    if (_button != null &&
        tracksDrag(terminal.mouseMode) &&
        _controller.selection != null) {
      _controller.clearSelection();
    }
  }

  void _onTapUp(TapUpDetails details, CellOffset cell) {
    if (!HardwareKeyboard.instance.isControlPressed) return;
    final lines = terminal.buffer.lines;
    if (cell.y < 0 || cell.y >= lines.length) return;
    final url = urlAt(lineText(lines[cell.y]), cell.x);
    if (url != null) widget.openUrl(url);
  }

  // ---- search ------------------------------------------------------------

  /// Shows the search field, as Ctrl+Shift+F does.
  void openFind() => setState(() => _finding = true);

  void _closeFind() {
    _highlight?.dispose();
    _highlight = null;
    _findCtrl.clear();
    setState(() {
      _finding = false;
      _hits = const [];
    });
    _termFocus.requestFocus();
  }

  void _search(String q) {
    final lines = terminal.buffer.lines;
    _hits = findAll([
      for (var y = 0; y < lines.length; y++) lineText(lines[y]),
    ], q);
    _hit = _hits.length - 1; // newest output first
    _showHit();
  }

  void _step(int d) {
    if (_hits.isEmpty) return;
    _hit = (_hit + d) % _hits.length;
    _showHit();
  }

  void _showHit() {
    _highlight?.dispose();
    _highlight = null;
    if (_hits.isNotEmpty) {
      final h = _hits[_hit];
      final b = terminal.buffer;
      _highlight = _controller.highlight(
        p1: b.createAnchor(h.start, h.line),
        p2: b.createAnchor(h.end, h.line),
        color: context.look.warning.withValues(alpha: .35),
      );
      if (_scroll.hasClients) {
        final lineHeight = _viewKey.currentState!.renderTerminal.lineHeight;
        final target = (h.line - 3) * lineHeight;
        _scroll.jumpTo(target.clamp(0, _scroll.position.maxScrollExtent));
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        if (_finding) _findBar(context),
        Expanded(
          child: Actions(
            actions: {
              CopyTerminalTextIntent: CallbackAction<CopyTerminalTextIntent>(
                onInvoke: (_) => _copy(),
              ),
            },
            child: Listener(
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUp,
              onPointerCancel: _onPointerUp,
              onPointerHover: _onPointerHover,
              onPointerSignal: (e) {
                if (e is PointerScrollEvent) {
                  _onWheel(e.scrollDelta.dy, e.position);
                }
              },
              // Touchpads scroll by pan gestures; fingers moving down show
              // older output, as with a drag.
              onPointerPanZoomStart: (_) => _wheelRest = 0,
              onPointerPanZoomUpdate: (e) =>
                  _onWheel(-e.panDelta.dy, e.position),
              // While the agent takes the wheel, xterm must not also scroll
              // its scrollback or, in the alternate screen, send arrow keys.
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  physics: _wheelToAgent
                      ? const NeverScrollableScrollPhysics()
                      : null,
                ),
                child: TerminalView(
                  terminal,
                  key: _viewKey,
                  controller: _controller,
                  scrollController: _scroll,
                  focusNode: _termFocus,
                  autofocus: true,
                  shortcuts: kTerminalShortcuts,
                  onKeyEvent: _onKey,
                  onTapUp: _onTapUp,
                  theme: terminalTheme(context.look),
                  padding: EdgeInsets.fromLTRB(
                    widget.side,
                    LookSpace.xs,
                    LookSpace.s,
                    LookSpace.s,
                  ),
                  textStyle: TerminalStyle(
                    fontFamily: lookFontCode,
                    fontSize: widget.fontSize,
                    // As tall as its letters: more, and boxes no longer join.
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _copy() async {
    final sel = _controller.selection;
    if (sel == null) return;
    await Clipboard.setData(
      ClipboardData(text: selectionText(terminal.buffer, sel)),
    );
  }

  Widget _findBar(BuildContext context) {
    final count = _findCtrl.text.isEmpty
        ? ''
        : _hits.isEmpty
        ? 'No matches'
        : '${_hit + 1} of ${_hits.length}';
    return Padding(
      padding: EdgeInsets.fromLTRB(widget.side, 2, LookSpace.xl, LookSpace.s),
      child: Row(
        children: [
          Flexible(
            flex: 3,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): _closeFind,
                  const SingleActivator(
                    LogicalKeyboardKey.enter,
                    shift: true,
                  ): () =>
                      _step(-1),
                },
                child: TextField(
                  key: const ValueKey('find-field'),
                  controller: _findCtrl,
                  autofocus: true,
                  onChanged: _search,
                  onSubmitted: (_) => _step(1),
                  style: context.words.bodyMedium,
                  decoration: const InputDecoration(
                    hintText: 'Find in the output',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: LookSpace.s),
          IconButton(
            key: const ValueKey('find-prev'),
            tooltip: 'Previous match',
            onPressed: _hits.isEmpty ? null : () => _step(-1),
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
          ),
          IconButton(
            key: const ValueKey('find-next'),
            tooltip: 'Next match',
            onPressed: _hits.isEmpty ? null : () => _step(1),
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          IconButton(
            key: const ValueKey('find-close'),
            tooltip: 'Close search',
            onPressed: _closeFind,
            icon: const Icon(Icons.close_rounded),
          ),
          const SizedBox(width: LookSpace.m),
          Expanded(
            child: Text(
              count,
              overflow: TextOverflow.ellipsis,
              style: context.words.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
