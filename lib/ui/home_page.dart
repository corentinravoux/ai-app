import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/layout.dart';
import '../core/alcf_cli.dart';
import '../core/profiles.dart';
import '../look/look.dart';
import 'host_dialog.dart';
import 'new_session_dialog.dart';
import 'parts.dart';
import 'sidebar.dart';
import 'terminal_tab.dart';

typedef ConfigureAction = Future<void> Function(
  BuildContext context,
  AppState state,
  Profile profile,
);

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.state,
    this.onConfigure,
    this.pickFolder,
  });

  final AppState state;
  final ConfigureAction? onConfigure;
  final PickFolder? pickFolder;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AppState get state => widget.state;

  /// True while a session is being dragged: the panes then take drops.
  bool _dragging = false;

  /// Pane and zone under a dragged session, for the drop preview.
  (int, DropZone)? _hover;

  final _stackKey = GlobalKey();
  final _scaffold = GlobalKey<ScaffoldState>();

  void _setDragging(bool v) {
    if (v == _dragging) return;
    setState(() {
      _dragging = v;
      if (!v) _hover = null;
    });
  }

  Future<void> _open(BuildContext context, ProfileStatus s) async {
    final p = s.profile;
    if (p.isLocal) return _openLocal(context, s);
    String? warning;
    final status = await state.statusFor(p);
    final c = state.choiceFor(p);
    if (c != null && status == ModelStatus.queued) {
      warning =
          '${c.model} is queued on ${c.cluster}. The first answer can '
          'take several minutes while it loads.';
    } else if (c != null && status == ModelStatus.offline) {
      warning =
          '${c.model} is not loaded on ${c.cluster}. ALCF starts it on '
          'the first request, which can take several minutes.';
    }
    if (!context.mounted) return;
    final cwd = await showNewSessionDialog(
      context,
      agentAndPlace(p),
      state.defaultCwd,
      recent: state.recentFolders,
      warning: warning,
      pickFolder: widget.pickFolder,
    );
    if (cwd != null) state.open(p, cwd);
  }

  Future<void> _openLocal(BuildContext context, ProfileStatus s) async {
    final p = s.profile;
    final cwd = await showNewSessionDialog(
      context,
      agentAndPlace(p),
      state.defaultCwd,
      recent: state.recentFolders,
      pickFolder: widget.pickFolder,
    );
    if (cwd == null) return;
    final err = await state.openLocal(p, cwd);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  void _showNotice(BuildContext context) {
    final n = state.notice;
    if (n == null) return;
    state.notice = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(n)));
      }
    });
  }

  /// Closes session [i], after asking when it still runs.
  Future<void> _close(BuildContext context, int i) async {
    final t = state.tabs[i];
    if (t.running) {
      final stop = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Stop ${sessionName(t, state)}?'),
          content: const Text(
            'The agent is still running. Stopping it loses anything it has '
            'not saved.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Stop session',
                style: TextStyle(color: context.look.bad),
              ),
            ),
          ],
        ),
      );
      if (stop != true) return;
    }
    final now = state.tabs.indexOf(t);
    if (now >= 0) state.close(now);
  }

  /// Below this width the menu opens over the page.
  static const _narrow = 700.0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      // The notice is read on every state change, not only on a full build.
      builder: (context, _) => _withNotice(
        context,
        LayoutBuilder(
          builder: (context, box) {
            final narrow = box.maxWidth < _narrow;
            final page = _page(context, narrow);
            return Scaffold(
              key: _scaffold,
              drawer: narrow
                  ? Drawer(
                      width: MenuSize.width,
                      shape: const RoundedRectangleBorder(),
                      backgroundColor: context.look.surface,
                      child: _menu(context),
                    )
                  : null,
              body: narrow
                  ? Column(
                      children: [
                        _TopBar(
                          state: state,
                          onMenu: () => _scaffold.currentState?.openDrawer(),
                          onDragging: _setDragging,
                        ),
                        Expanded(child: page),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: MenuSize.width,
                          child: FocusTraversalGroup(child: _menu(context)),
                        ),
                        Expanded(child: FocusTraversalGroup(child: page)),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _menu(BuildContext context) {
    // In a small window the menu is over the page: it goes away once used.
    void leave() => _scaffold.currentState?.closeDrawer();
    return Sidebar(
      state: state,
      onSelect: (i) {
        leave();
        state.select(i);
      },
      onClose: (i) => _close(context, i),
      onDragging: _setDragging,
      onOpen: (s) {
        leave();
        _open(context, s);
      },
      onConfigure: (s) => widget.onConfigure?.call(context, state, s.profile),
      onAddHost: state.registry == null
          ? null
          : () => showHostDialog(context, state),
      onEditHost: state.registry == null
          ? null
          : (h) => showHostDialog(context, state, editing: h),
    );
  }

  Widget _page(BuildContext context, bool narrow) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Trouble(state: state, narrow: narrow),
      Expanded(
        child: state.tabs.isEmpty
            ? _EmptyState(state: state, narrow: narrow)
            : _panesView(narrow),
      ),
    ],
  );

  Widget _withNotice(BuildContext context, Widget child) {
    _showNotice(context);
    return child;
  }

  static const _divider = 7.0;

  /// Above the terminal: the head of the page, or the smaller one of a pane.
  double _headHeight(bool narrow) =>
      state.isSplit || narrow ? 64 : LookSize.pageTop + LookSize.control + 14;

  /// Left of the terminal and of its head.
  double _side(bool narrow) =>
      state.isSplit || narrow ? LookSpace.xl : LookSize.pageSide;

  /// The panes, laid out from the split tree. Every terminal lives in one
  /// Stack, placed over the pane that shows it (or hidden behind the first
  /// one), so moving a tab between panes never restarts its process.
  Widget _panesView(bool narrow) {
    return LayoutBuilder(
      builder: (context, box) {
        final geo = measure(
          state.layout,
          Rect.fromLTWH(0, 0, box.maxWidth, box.maxHeight),
          divider: _divider,
        );
        final panes = state.panes;
        final head = _headHeight(narrow), side = _side(narrow);
        final first = geo.panes[panes.first.id]!;
        Rect body(Rect r) =>
            Rect.fromLTRB(r.left, r.top + head, r.right, r.bottom);
        return Stack(
          key: _stackKey,
          children: [
            for (var i = 0; i < state.tabs.length; i++)
              _terminal(i, geo, body(first), body, side),
            for (var p = 0; p < panes.length; p++)
              _paneHead(p, panes[p], geo.panes[panes[p].id]!, head, narrow),
            for (final d in geo.dividers)
              Positioned.fromRect(
                rect: d.rect,
                child: _Divider(
                  sideBySide: d.split.sideBySide,
                  onDrag: (delta) =>
                      state.setRatio(d.split, d.split.ratio + delta / d.extent),
                  onReset: () => state.setRatio(d.split, 0.5),
                ),
              ),
            if (_dragging)
              for (var p = 0; p < panes.length; p++)
                _dropTarget(p, panes[p].id, geo.panes[panes[p].id]!),
            if (_hover case (final id, final zone)?)
              if (geo.panes[id] case final rect?)
                Positioned.fromRect(
                  rect: previewRect(rect, zone),
                  child: IgnorePointer(
                    child: _DropHint(
                      zone == DropZone.center ? 'Show here' : 'Split here',
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  /// The head of a pane showing a session, or the words of an empty one.
  Widget _paneHead(
    int order,
    PaneNode pane,
    Rect rect,
    double height,
    bool narrow,
  ) {
    final tab = state.paneTabs[order];
    final focused = state.focus == pane.id;
    if (tab == null) {
      return Positioned.fromRect(
        key: ValueKey('pane-${pane.id}'),
        rect: rect,
        child: _EmptyPane(
          order: order,
          focused: focused && state.isSplit,
          onTap: () => state.focusPane(pane.id),
          onClose: state.isSplit ? () => state.closePane(pane.id) : null,
        ),
      );
    }
    return Positioned(
      key: ValueKey('pane-${pane.id}'),
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapDown: (_) => state.focusPane(pane.id),
        child: SessionHead(
          state: state,
          tab: tab,
          order: order,
          small: state.isSplit || narrow,
          focused: focused,
          onFind: () => _terminalKey(tab).currentState?.openFind(),
          onRestart: () => state.restart(state.tabs.indexOf(tab)),
          onClose: () => _close(context, state.tabs.indexOf(tab)),
          onSplit: (side) => state.splitPane(pane.id, side),
          onClosePane: state.isSplit ? () => state.closePane(pane.id) : null,
        ),
      ),
    );
  }

  GlobalObjectKey<TerminalTabState> _terminalKey(OpenTab t) =>
      GlobalObjectKey(t);

  Widget _terminal(
    int i,
    LayoutGeometry geo,
    Rect hiddenRect,
    Rect Function(Rect) body,
    double side,
  ) {
    final t = state.tabs[i];
    final pane = state.paneOf(i);
    return Positioned.fromRect(
      key: ValueKey('term-${t.id}'),
      rect: pane == null ? hiddenRect : body(geo.panes[pane]!),
      child: Offstage(
        offstage: pane == null,
        child: Listener(
          onPointerDown: (_) {
            if (pane != null) state.focusPane(pane);
          },
          child: TerminalTab(
            key: _terminalKey(t),
            side: side,
            spec: t.spec,
            start: state.start,
            title: t.title,
            onExit: (code) => state.markExited(t, code),
            fontSize: state.fontSize,
            onZoom: state.zoom,
          ),
        ),
      ),
    );
  }

  /// A dragged session over a pane: the middle shows it there, a band along an
  /// edge splits the pane on that side (see [zoneAt]).
  Widget _dropTarget(int order, int paneId, Rect rect) {
    DropZone zone(Offset global) {
      final box = _stackKey.currentContext!.findRenderObject() as RenderBox;
      final local = box.globalToLocal(global);
      return zoneAt(
        (local.dx - rect.left) / rect.width,
        (local.dy - rect.top) / rect.height,
      );
    }

    return Positioned.fromRect(
      key: ValueKey('drop-$order'),
      rect: rect,
      child: DragTarget<int>(
        onMove: (d) {
          final z = zone(d.offset);
          if (_hover != (paneId, z)) setState(() => _hover = (paneId, z));
        },
        onLeave: (_) {
          if (_hover?.$1 == paneId) setState(() => _hover = null);
        },
        onAcceptWithDetails: (d) {
          final i = state.tabs.indexWhere((t) => t.id == d.data);
          if (i >= 0) {
            final side = sideOf(zone(d.offset));
            if (side == null) {
              state.showInPane(paneId, i);
            } else {
              state.splitPane(paneId, side, tabIndex: i);
            }
          }
          _setDragging(false);
        },
        builder: (context, _, _) => const SizedBox.expand(),
      ),
    );
  }
}

/// The top of a small window: the menu, then the sessions that are open.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.state,
    required this.onMenu,
    required this.onDragging,
  });

  final AppState state;
  final VoidCallback onMenu;
  final ValueChanged<bool> onDragging;

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    color: context.look.surface,
    padding: const EdgeInsets.symmetric(horizontal: LookSpace.m),
    child: Row(
      children: [
        IconButton(
          key: const ValueKey('open-menu'),
          tooltip: 'Menu',
          onPressed: onMenu,
          icon: const Icon(Icons.menu_rounded),
        ),
        const SizedBox(width: LookSpace.s),
        Expanded(
          child: state.tabs.isEmpty
              ? Text(
                  'AI app',
                  style: context.words.bodyLarge!.copyWith(
                    fontWeight: LookWeight.strong,
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (i, t) in state.tabs.indexed)
                        SessionDrag(
                          id: t.id,
                          name: sessionName(t, state),
                          onDragging: onDragging,
                          child: LookTabs(
                            [
                              [
                                sessionName(t, state),
                                ?sessionNote(t, state),
                              ].join(', '),
                            ],
                            selected: state.paneOf(i) == state.focus ? 0 : 1,
                            onChanged: (_) => state.select(i),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    ),
  );
}

/// What stops the agents on ALCF, above the page.
class _Trouble extends StatelessWidget {
  const _Trouble({required this.state, required this.narrow});

  final AppState state;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final LookProblem problem;
    if (!state.alcfAvailable) {
      problem = const LookProblem(
        'The agents on ALCF need alcf-ai and alcf-tokens.',
        todo:
            'Install them with uv tool install alcf-ai and '
            'uv tool install alcf-tokens, then restart.',
        warning: true,
      );
    } else if (!state.alcfLoggedIn) {
      problem = LookProblem(
        'You are not signed in to ALCF.',
        todo: 'Its agents need a login, which lasts 30 days.',
        warning: true,
        action: Row(
          spacing: LookSpace.s,
          children: [
            FilledButton(
              onPressed: state.openLogin,
              child: const Text('Log in'),
            ),
            IconButton(
              tooltip: 'Check again',
              onPressed: state.refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      );
    } else {
      return const SizedBox.shrink();
    }
    final side = narrow ? LookSpace.xl : LookSize.pageSide;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        side,
        narrow ? LookSpace.l : LookSize.pageTop,
        side,
        0,
      ),
      child: LookTrouble([problem]),
    );
  }
}

/// Above a terminal: which session, where its requests go, in which folder,
/// and what can be done with it. Running on the wrong backend is the failure
/// this app exists to prevent: the route is always there, under the name when
/// the line is too short for both.
class SessionHead extends StatelessWidget {
  const SessionHead({
    super.key,
    required this.state,
    required this.tab,
    required this.order,
    required this.small,
    required this.focused,
    required this.onFind,
    required this.onRestart,
    required this.onClose,
    required this.onSplit,
    required this.onClosePane,
  });

  final AppState state;
  final OpenTab tab;

  /// Position of the pane, for widget keys.
  final int order;

  /// One pane among several, or a small window.
  final bool small;

  /// In a split view, the name of the focused pane alone is in ink.
  final bool focused;
  final VoidCallback onFind, onRestart, onClose;
  final ValueChanged<Side> onSplit;

  /// Null when there is one pane.
  final VoidCallback? onClosePane;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final look = context.look, words = context.words;
      final tight = box.maxWidth < 300;
      final side = tight
          ? LookSpace.m
          : (small ? LookSpace.xl : LookSize.pageSide);

      // From the last to the first: in a pane too thin for all, the last stay.
      final buttons = <(double, Widget)>[
        if (onClosePane != null)
          (
            LookSize.controlSmall,
            IconButton(
              key: ValueKey('close-pane-$order'),
              tooltip: 'Close this pane (the session keeps running)',
              onPressed: onClosePane,
              icon: const Icon(Icons.close_rounded),
            ),
          )
        else
          (
            small ? 66 : 116,
            Padding(
              padding: EdgeInsets.only(left: small ? LookSpace.s : 0),
              child: ElevatedButton(
                key: const ValueKey('close-session'),
                style: small ? lookSmall : null,
                onPressed: onClose,
                child: Text(
                  tab.running ? (small ? 'Stop' : 'Stop session') : 'Close',
                ),
              ),
            ),
          ),
        if (!tab.running)
          (
            small ? 78 : 84,
            Padding(
              padding: EdgeInsets.only(left: small ? LookSpace.s : 0),
              child: ElevatedButton(
                key: const ValueKey('restart-tab'),
                style: small ? lookSmall : null,
                onPressed: onRestart,
                child: const Text('Restart'),
              ),
            ),
          ),
        (
          LookSize.controlSmall,
          IconButton(
            key: ValueKey('split-down-$order'),
            tooltip: 'Split down',
            onPressed: () => onSplit(Side.bottom),
            icon: const Icon(Icons.horizontal_split_outlined),
          ),
        ),
        (
          LookSize.controlSmall,
          IconButton(
            key: ValueKey('split-right-$order'),
            tooltip: 'Split right (or drag a session to a pane edge)',
            onPressed: () => onSplit(Side.right),
            icon: const Icon(Icons.vertical_split_outlined),
          ),
        ),
        (
          LookSize.controlSmall,
          IconButton(
            key: ValueKey('find-$order'),
            tooltip: 'Find in the output (Ctrl+Shift+F)',
            onPressed: onFind,
            icon: const Icon(Icons.search_rounded),
          ),
        ),
      ];
      final gap = small ? 0.0 : LookSpace.s;
      var room = box.maxWidth - 2 * side;
      final actions = <Widget>[];
      for (final (width, button) in buttons) {
        if ((room -= width + gap) < 0) break;
        if (actions.isNotEmpty) actions.insert(0, SizedBox(width: gap));
        actions.insert(0, button);
      }

      final folder = tilde(tab.spec.cwd, state);
      final title = TextSpan(
        text: sessionName(tab, state),
        style: (small ? words.titleMedium! : words.headlineMedium!).copyWith(
          color: focused ? null : look.muted,
        ),
      );
      final note = TextSpan(
        text: [
          if (!tab.running) 'Ended. ',
          sessionRoute(tab),
          if (tab.profile != null) ', in ',
        ].join(),
        style: (small ? words.bodySmall! : words.bodyMedium!).copyWith(
          color: look.muted,
        ),
        children: [
          if (tab.profile != null)
            TextSpan(
              text: folder,
              style: const TextStyle(
                fontFamily: lookFontCode,
                fontSize: LookText.small,
              ),
            ),
        ],
      );
      Widget line(InlineSpan span) =>
          Text.rich(span, maxLines: 1, overflow: TextOverflow.ellipsis);
      final one = TextSpan(
        children: [
          title,
          const TextSpan(text: '   '),
          note,
        ],
      );
      final measure = TextPainter(
        text: one,
        maxLines: 1,
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final fits = !small && measure.width < room;
      measure.dispose();

      // Not see-through: a scrolled terminal can draw above its own top.
      return Container(
        color: look.ground,
        padding: EdgeInsets.fromLTRB(
          side,
          small ? 10 : (fits ? LookSize.pageTop : LookSpace.l),
          side,
          0,
        ),
        child: Tooltip(
          message: '${sessionRoute(tab)}, in $folder',
          waitDuration: const Duration(milliseconds: 700),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: small ? LookSize.controlSmall : LookSize.control,
                child: Row(
                  children: [
                    Expanded(child: line(fits ? one : title)),
                    ...actions,
                  ],
                ),
              ),
              if (!fits) line(note),
            ],
          ),
        ),
      );
    },
  );
}

/// No session is open.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.state, required this.narrow});

  final AppState state;
  final bool narrow;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.all(narrow ? LookSpace.xl : LookSize.pageSide),
    child: Align(
      alignment: Alignment.topLeft,
      child: LookEmpty(
        'Start a session',
        text:
            'Pick an agent in the menu. It opens here in a terminal, and keeps '
            'running while you look at another one.\n\n'
            'The agents on ALCF read their settings from the folder of the app, '
            'so your own Claude setup stays as it is.',
        action: state.canReopen > 0
            ? ElevatedButton(
                onPressed: state.reopenLast,
                child: Text('Reopen last sessions (${state.canReopen})'),
              )
            : null,
      ),
    ),
  );
}

/// A pane with no session yet (right after splitting with one session).
class _EmptyPane extends StatelessWidget {
  const _EmptyPane({
    required this.order,
    required this.focused,
    required this.onTap,
    required this.onClose,
  });
  final int order;
  final bool focused;
  final VoidCallback onTap;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => onTap(),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        LookSpace.xl,
        10,
        LookSpace.xl,
        LookSpace.xl,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nothing here yet',
                      style: context.words.titleMedium!.copyWith(
                        color: focused ? null : context.look.muted,
                      ),
                    ),
                    const SizedBox(height: LookSpace.xs),
                    Text(
                      'Start an agent from the menu, or drag a session here.',
                      style: context.words.bodyMedium!.copyWith(
                        color: context.look.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onClose != null)
            IconButton(
              key: ValueKey('close-pane-$order'),
              tooltip: 'Close this pane',
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    ),
  );
}

/// The line between two panes: drag to resize, double-click to even them.
class _Divider extends StatefulWidget {
  const _Divider({
    required this.sideBySide,
    required this.onDrag,
    required this.onReset,
  });

  /// True for a vertical line between panes side by side.
  final bool sideBySide;
  final ValueChanged<double> onDrag;
  final VoidCallback onReset;

  @override
  State<_Divider> createState() => _DividerState();
}

class _DividerState extends State<_Divider> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final v = widget.sideBySide;
    final line = _hover ? 3.0 : 1.0;
    return MouseRegion(
      cursor: v
          ? SystemMouseCursors.resizeColumn
          : SystemMouseCursors.resizeRow,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: v ? (d) => widget.onDrag(d.delta.dx) : null,
        onVerticalDragUpdate: v ? null : (d) => widget.onDrag(d.delta.dy),
        onDoubleTap: widget.onReset,
        child: Center(
          child: Container(
            width: v ? line : null,
            height: v ? null : line,
            color: _hover ? context.look.muted : context.look.line,
          ),
        ),
      ),
    );
  }
}

/// Shown over a pane while a dragged session is above it.
class _DropHint extends StatelessWidget {
  const _DropHint(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: context.look.select.withValues(alpha: .1),
      border: Border.all(color: context.look.select, width: 2),
      borderRadius: BorderRadius.circular(LookCorner.panel),
    ),
    alignment: Alignment.center,
    child: FloatingName(label),
  );
}
