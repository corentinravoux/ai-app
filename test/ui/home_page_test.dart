import 'dart:io';

import 'package:ai_app/ui/parts.dart';
import 'package:ai_app/app/app_state.dart';
import 'package:ai_app/app/layout.dart';
import 'package:ai_app/core/alcf_cli.dart';
import 'package:ai_app/core/app_store.dart';
import 'package:ai_app/core/guard.dart';
import 'package:ai_app/core/launch.dart';
import 'package:ai_app/core/profiles.dart';
import 'package:ai_app/core/runner.dart';
import 'package:ai_app/core/sandbox.dart';
import 'package:ai_app/ui/home_page.dart';
import 'package:ai_app/ui/terminal_tab.dart';
import 'package:ai_app/look/look.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_runner.dart';
import 'terminal_tab_test.dart' show FakePty;

void main() {
  late Directory tmp;
  late String realHome;
  late Sandbox sb;
  late FakeRunner runner;
  late List<LaunchSpec> started;

  AppState makeState({
    Set<String> missing = const {'codex', 'opencode'},
    bool tokenOk = true,
    AppStore? store,
  }) {
    runner = FakeRunner({
      '/bin/alcf-tokens test-token': (_) =>
          RunResult(0, '{"ready": $tokenOk}', ''),
    });
    started = [];
    return AppState(
      profiles: defaultProfiles(realHome),
      which: (exe) => missing.contains(exe) ? null : '/bin/$exe',
      sandbox: sb,
      alcf: AlcfCli(
        runner: runner,
        sandbox: sb,
        guard: RealConfigGuard([]),
        alcfExe: '/bin/alcf-ai',
        tokensExe: '/bin/alcf-tokens',
        uvCacheDir: '/uv',
        sharedSettingsPath: '$realHome/shared.json',
        parentEnv: {'HOME': realHome, 'PATH': '/bin'},
      ),
      start: (spec) {
        started.add(spec);
        return FakePty();
      },
      parentEnv: {'HOME': realHome, 'PATH': '/bin'},
      defaultCwd: tmp.path,
      store: store ?? AppStore('${tmp.path}/state.json'),
    );
  }

  Future<AppState> pump(
    WidgetTester tester,
    AppState state, {
    Future<String?> Function()? pickFolder,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.runAsync(state.refresh);
    await tester.pumpWidget(
      MaterialApp(
        theme: lookTheme(Look.dark),
        home: HomePage(state: state, pickFolder: pickFolder),
      ),
    );
    await tester.pump();
    return state;
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('aiapp_home_');
    realHome = '${tmp.path}/home';
    Directory('$realHome/.globus').createSync(recursive: true);
    sb = Sandbox(
      root: '$realHome/.local/share/alcfai/home',
      realHome: realHome,
    );
    // Claude and Pi already configured in the sandbox.
    File('${sb.claudeDir}/settings.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"env": {"ANTHROPIC_BASE_URL": "https://x/resource_server/minerva/api", "ANTHROPIC_MODEL": "inkling-bf16"}}',
      );
    File('${sb.home}/.pi/agent/models.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"providers": {"alcf-inference-service-x": {}}}');
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  MenuRow row(WidgetTester t, String key) =>
      t.widget<MenuRow>(find.byKey(ValueKey(key)));

  testWidgets('sidebar disables profiles whose binary is missing', (
    tester,
  ) async {
    await pump(tester, makeState());
    expect(find.text('Codex'), findsOneWidget);
    expect(find.text('not installed'), findsNWidgets(2));
    expect(row(tester, 'open-codex-alcf').onTap, isNull);
    expect(find.byKey(const ValueKey('configure-codex-alcf')), findsNothing);
    expect(row(tester, 'open-pi-alcf').onTap, isNotNull);
  });

  testWidgets('unconfigured ALCF profile offers Configure, not Open', (
    tester,
  ) async {
    File('${sb.home}/.pi/agent/models.json').deleteSync();
    await pump(tester, makeState());
    expect(find.byKey(const ValueKey('open-pi-alcf')), findsNothing);
    expect(find.byKey(const ValueKey('setup-pi-alcf')), findsOneWidget);
  });

  testWidgets('open adds a tab and selects it; close removes it', (
    tester,
  ) async {
    final state = await pump(tester, makeState());
    expect(find.text('Start a session'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('open-claude-alcf')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(state.tabs.length, 1);
    expect(state.active, 0);
    expect(started.single.env['CLAUDE_CONFIG_DIR'], sb.claudeDir);
    expect(find.textContaining('minerva'), findsWidgets);

    state.open(state.profiles.first, tmp.path);
    await tester.pump();
    expect(state.tabs.map((t) => t.title), [
      'Claude · ALCF',
      'Claude · ALCF (2)',
    ]);
    expect(state.active, 1);

    await tester.tap(find.byKey(const ValueKey('close-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Stop session'),
      ),
    );
    await tester.pumpAndSettle();
    expect(state.tabs.length, 1);
    expect(state.active, 0);
  });

  testWidgets('login banner shows when the ALCF login is missing', (
    tester,
  ) async {
    final state = await pump(tester, makeState(tokenOk: false));
    expect(state.alcfLoggedIn, isFalse);
    expect(find.text('Log in'), findsOneWidget);
    await tester.tap(find.text('Log in'));
    await tester.pump();
    expect(started.single.executable, '/bin/alcf-tokens');
    expect(started.single.args, ['login', 'inference']);
  });

  Future<void> openVia(WidgetTester tester, String id) async {
    await tester.tap(find.byKey(ValueKey('open-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('closing a running session asks first', (tester) async {
    final state = await pump(tester, makeState());
    state.open(state.profiles.first, tmp.path);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('close-tab-0')));
    await tester.pumpAndSettle();
    expect(find.text('Stop ${tmp.path.split('/').last}?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(state.tabs.length, 1);
    await tester.tap(find.byKey(const ValueKey('close-tab-0')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Stop session'),
      ),
    );
    await tester.pumpAndSettle();
    expect(state.tabs, isEmpty);
  });

  testWidgets('an ended session closes at once and can be restarted', (
    tester,
  ) async {
    final state = await pump(tester, makeState());
    state.open(state.profiles.first, tmp.path);
    await tester.pump();
    expect(find.byKey(const ValueKey('restart-tab')), findsNothing);
    final first = state.tabs.single;
    state.markExited(first, 2);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('restart-tab')));
    await tester.pump();
    expect(state.tabs.single.id, isNot(first.id));
    expect(started.length, 2);
    state.markExited(state.tabs.single, 0);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('close-tab-0')));
    await tester.pumpAndSettle();
    expect(state.tabs, isEmpty);
  });

  testWidgets('empty screen offers to reopen the last sessions', (
    tester,
  ) async {
    final store = AppStore('${tmp.path}/state.json')
      ..lastTabs = [SavedTab('pi-alcf', tmp.path)];
    final state = await pump(tester, makeState(store: store));
    await tester.tap(find.text('Reopen last sessions (1)'));
    await tester.pump();
    expect(state.tabs.single.profile!.id, 'pi-alcf');
    expect(find.text('Reopen last sessions (1)'), findsNothing);
  });

  testWidgets('new-session dialog offers recent folders and a folder picker', (
    tester,
  ) async {
    final a = Directory('${tmp.path}/a')..createSync();
    final b = Directory('${tmp.path}/b')..createSync();
    final store = AppStore('${tmp.path}/state.json')..addRecent(a.path);
    final state = await pump(
      tester,
      makeState(store: store),
      pickFolder: () async => b.path,
    );
    await openVia(tester, 'pi-alcf');
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(find.byKey(const ValueKey('recent-0')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('recent-0')));
    await tester.pump();
    expect(field.controller!.text, a.path);
    await tester.tap(find.text('Browse'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, b.path);
    await tester.tap(find.byKey(const ValueKey('recent-0')));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(state.tabs.single.spec.cwd, a.path);
  });

  testWidgets('new-session dialog warns when the model is queued', (
    tester,
  ) async {
    final state = makeState();
    runner.handlers['/bin/alcf-ai ls-jobs minerva'] = (_) =>
        const RunResult(0, "{'queued': [{'Models': 'inkling-bf16'}]}", '');
    await pump(tester, state);
    await openVia(tester, 'claude-alcf');
    expect(
      find.text(
        'inkling-bf16 is queued on minerva. The first answer can '
        'take several minutes while it loads.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('zoom reaches the terminal font', (tester) async {
    final state = await pump(tester, makeState());
    state.open(state.profiles.first, tmp.path);
    await tester.pump();
    state.zoom(1);
    await tester.pump();
    final view = tester.widget<TerminalTab>(find.byType(TerminalTab));
    expect(view.fontSize, state.fontSize);
    expect(view.onZoom, isNotNull);
  });

  testWidgets('a small window puts the menu away and restarts nothing', (
    tester,
  ) async {
    final state = await pump(tester, makeState());
    state.open(state.profiles.first, tmp.path);
    await tester.pump();
    await tester.binding.setSurfaceSize(const Size(500, 700));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-pi-alcf')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('open-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-pi-alcf')), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-pi-alcf')), findsOneWidget);
    expect(started.length, 1);
    expect(find.byType(TerminalTab), findsOneWidget);
  });

  testWidgets('sidebar shows the remembered Pi model', (tester) async {
    final store = AppStore('${tmp.path}/state.json')
      ..choices['pi-alcf'] = const AgentChoice('minerva', 'gpt-oss-120b');
    await pump(tester, makeState(store: store));
    expect(find.text('gpt-oss-120b'), findsOneWidget);
    expect(
      find.byTooltip('minerva, model gpt-oss-120b. Change model or cluster'),
      findsOneWidget,
    );
  });

  group('split view', () {
    Future<AppState> twoTabs(WidgetTester tester) async {
      final state = await pump(tester, makeState());
      state.open(state.profiles.first, tmp.path);
      state.open(state.profiles[1], tmp.path);
      await tester.pump();
      return state;
    }

    // Terminal area of the 1280x800 test window: x 268..1280, y 80..800.
    Future<void> dragTab(WidgetTester tester, int i, Offset to) async {
      final from = tester.getCenter(find.byKey(ValueKey('tab-chip-$i')));
      final g = await tester.startGesture(from);
      await g.moveBy(const Offset(30, 30));
      await tester.pump();
      await g.moveTo(to);
      await tester.pump();
      await g.moveTo(to + const Offset(1, 1));
      await tester.pump();
      await g.up();
      await tester.pump();
    }

    testWidgets('split right / down buttons; closing a pane keeps tabs', (
      tester,
    ) async {
      final state = await twoTabs(tester);
      expect(find.byType(TerminalTab), findsOneWidget);
      final ptys = started.length;
      await tester.tap(find.byKey(const ValueKey('split-right-0')));
      await tester.pump();
      expect(find.byType(TerminalTab), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('split-down-1')));
      await tester.pump();
      expect(state.panes.length, 3);
      expect(
        find.text('Start an agent from the menu, or drag a session here.'),
        findsOneWidget,
      );
      expect(started.length, ptys, reason: 'no session restarted');
      await tester.tap(find.byKey(const ValueKey('close-pane-2')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('close-pane-1')));
      await tester.pump();
      expect(state.isSplit, isFalse);
      expect(state.tabs.length, 2);
      expect(find.byType(TerminalTab), findsOneWidget);
    });

    testWidgets('dragging a tab to the right edge splits right', (
      tester,
    ) async {
      final state = await twoTabs(tester); // shows tab 1
      final ptys = started.length;
      await dragTab(tester, 1, const Offset(1240, 450));
      expect(state.isSplit, isTrue);
      expect((state.layout as SplitNode).sideBySide, isTrue);
      expect(state.paneTabs.map((t) => t?.id), [
        state.tabs[0].id,
        state.tabs[1].id,
      ]);
      expect(find.byType(TerminalTab), findsNWidgets(2));
      expect(started.length, ptys, reason: 'no session restarted');
    });

    testWidgets('dragging a tab to the bottom edge splits down', (
      tester,
    ) async {
      final state = await twoTabs(tester);
      await dragTab(tester, 0, const Offset(770, 780));
      expect((state.layout as SplitNode).sideBySide, isFalse);
      expect(state.paneTabs.last!.id, state.tabs[0].id);
    });

    testWidgets('dragging a tab to the middle of a pane shows it there', (
      tester,
    ) async {
      final state = await twoTabs(tester); // shows tab 1
      await dragTab(tester, 0, const Offset(770, 450));
      expect(state.isSplit, isFalse);
      expect(state.paneTabs.single!.id, state.tabs[0].id);
    });

    testWidgets('clicking a pane focuses it; tabs then open there', (
      tester,
    ) async {
      final state = await twoTabs(tester);
      state.splitPane(state.focus, Side.right); // [tab1 | tab0], focus right
      await tester.pump();
      await tester.tapAt(const Offset(500, 450)); // left pane
      await tester.pump();
      expect(state.focusIndex, 0);
      state.open(state.profiles.first, tmp.path);
      await tester.pump();
      expect(state.paneTabs.first!.id, state.tabs.last.id);
      await tester.pump(const Duration(seconds: 1)); // xterm's tap timer
    });
  });
}
