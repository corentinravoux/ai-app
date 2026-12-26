import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../core/agents.dart';
import '../core/host_client.dart';
import '../core/hosts.dart';
import '../core/local_launch.dart';
import '../look/look.dart';
import 'host_tile.dart';
import 'parts.dart';

/// The order of the agents in each group.
const _order = [
  AgentKind.pi,
  AgentKind.opencode,
  AgentKind.codex,
  AgentKind.qwen,
  AgentKind.claude,
];

/// The menu: the sessions that are open, then what can be started and where.
class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onClose,
    required this.onDragging,
    required this.onOpen,
    required this.onConfigure,
    this.onEditHost,
    this.onAddHost,
  });

  final AppState state;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onClose;
  final ValueChanged<bool> onDragging;
  final void Function(ProfileStatus) onOpen;
  final void Function(ProfileStatus) onConfigure;

  /// Opens the host dialog; null hides the edit buttons.
  final void Function(ModelHost)? onEditHost;
  final VoidCallback? onAddHost;

  @override
  Widget build(BuildContext context) {
    final alcf = [
      for (final kind in _order)
        ...state.statuses.where(
          (s) => s.profile.isAlcf && s.profile.kind == kind,
        ),
    ];
    final native = state.statuses.where((s) => s.profile.isNative);
    return LookSide(
      logo: const Logo(),
      name: 'AI app',
      last: [
        if (onAddHost != null && state.hostClient != null)
          Padding(
            padding: const EdgeInsets.only(top: LookSpace.s),
            child: MenuRow(
              'Add a computer…',
              key: const ValueKey('add-host'),
              onTap: onAddHost,
            ),
          ),
      ],
      children: [
        if (state.tabs.isNotEmpty) const MenuGroup('Open', first: true),
        for (var i = 0; i < state.tabs.length; i++) _session(context, i),
        MenuGroup(
          'New, on ALCF',
          first: state.tabs.isEmpty,
          end: state.alcfAvailable
              ? Text(
                  state.alcfLoggedIn ? 'signed in' : 'not signed in',
                  style: context.words.bodySmall!.copyWith(
                    color: state.alcfLoggedIn ? null : context.look.warning,
                  ),
                )
              : null,
        ),
        if (!state.alcfAvailable) MenuWords(state.alcfMissing),
        for (final s in alcf) _alcf(context, s),
        if (state.hostClient != null)
          for (final h in state.hosts) ..._host(context, h),
        if (native.isNotEmpty) const MenuGroup('New, on your accounts'),
        for (final s in native)
          _agent(
            context,
            s,
            end: Text(placeOf(s.profile)),
            why: 'New session. ${state.describeRoute(s.profile)}',
          ),
      ],
    );
  }

  Widget _session(BuildContext context, int i) {
    final t = state.tabs[i];
    final pane = state.paneOf(i);
    final note = sessionNote(t, state);
    final row = MenuRow(
      sessionName(t, state),
      on: pane != null && pane == state.focus,
      shown: pane != null,
      why: '${sessionRoute(t)}, in ${tilde(t.spec.cwd, state)}',
      onTap: () => onSelect(i),
      end: note == null
          ? null
          : Text(note, style: TextStyle(color: context.look.muted)),
      over: IconButton(
        key: ValueKey('close-tab-$i'),
        tooltip: t.running ? 'Stop session' : 'Close session',
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size.square(24)),
          fixedSize: WidgetStatePropertyAll(Size.square(24)),
        ),
        onPressed: () => onClose(i),
        icon: const Icon(Icons.close_rounded, size: 17),
      ),
    );
    return SessionDrag(
      key: ValueKey('tab-chip-$i'),
      id: t.id,
      name: sessionName(t, state),
      onDragging: onDragging,
      child: row,
    );
  }

  /// An agent on ALCF: the row starts it, the model at its end opens the
  /// choice of model and cluster. Before a model is chosen, both open it.
  Widget _alcf(BuildContext context, ProfileStatus s) {
    final id = s.profile.id;
    if (!s.installed || !state.alcfAvailable) return _agent(context, s);
    if (!s.configured) {
      return MenuRow(
        agentName(s.profile),
        key: ValueKey('setup-$id'),
        start: true,
        why: 'Choose its cluster and model first',
        onTap: () => onConfigure(s),
        end: const _Model('choose'),
      );
    }
    final c = state.choiceFor(s.profile);
    return _agent(
      context,
      s,
      end: _Choice(
        key: ValueKey('configure-$id'),
        model: c == null ? 'change' : c.model.split('/').last,
        tooltip: [
          if (c != null) '${c.cluster}, model ${c.model}.',
          'Change model or cluster',
        ].join(' '),
        onPressed: () => onConfigure(s),
      ),
    );
  }

  List<Widget> _host(BuildContext context, ModelHost h) {
    final agents = state.statuses.where((s) => s.profile.hostId == h.id);
    final reasons = {for (final s in agents) s.profile.id: _blocked(s)};
    // What stops several agents is said once, under the name of the machine.
    final all = reasons.values.nonNulls;
    final shared = all
        .where((r) => all.where((x) => x == r).length > 1)
        .firstOrNull;
    final ready = state.statusOfHost(h.id)?.state == ServerState.ready;
    return [
      HostTile(
        state: state,
        host: h,
        problem: ready ? shared : null,
        onEdit: onEditHost == null ? null : () => onEditHost!(h),
      ),
      for (final s in agents) ...[
        _agent(context, s),
        if (reasons[s.profile.id] case final why?
            when ready && s.installed && why != shared)
          MenuWords(_short(s, why), inside: true),
      ],
    ];
  }

  /// Why a local profile cannot open, or null.
  String? _blocked(ProfileStatus s) =>
      switch (s.profile.isLocal ? state.readinessOf(s.profile) : null) {
        LocalBlocked(:final reason) => reason,
        _ => null,
      };

  /// The size of the window is said above: under the row, what it needs.
  String _short(ProfileStatus s, String why) {
    final ctx = state.statusOfHost(s.profile.hostId!)?.ctx;
    final needs = s.profile.localAgent!.minCtx;
    return ctx != null && ctx < needs
        ? 'Needs a ${needs ~/ 1024}K window'
        : why;
  }

  Widget _agent(
    BuildContext context,
    ProfileStatus s, {
    Widget? end,
    String? why,
  }) {
    final id = s.profile.id;
    final can = state.canOpen(s);
    return MenuRow(
      agentName(s.profile),
      key: ValueKey('open-$id'),
      start: true,
      why: can
          ? (why ?? 'New session')
          : !s.installed
          ? '${s.profile.kind.exe} is not installed'
          : _blocked(s) ?? state.alcfMissing,
      onTap: can ? () => onOpen(s) : null,
      end: s.installed ? end : const Text('not installed'),
    );
  }
}

/// A session taken from its row to a pane, or to its edge.
class SessionDrag extends StatelessWidget {
  const SessionDrag({
    super.key,
    required this.id,
    required this.name,
    required this.onDragging,
    required this.child,
  });

  final int id;
  final String name;
  final ValueChanged<bool> onDragging;
  final Widget child;

  @override
  Widget build(BuildContext context) => Draggable<int>(
    data: id,
    // Drop zones are found from the pointer, so anchor the feedback there.
    dragAnchorStrategy: pointerDragAnchorStrategy,
    onDragStarted: () => onDragging(true),
    onDragEnd: (_) => onDragging(false),
    onDraggableCanceled: (_, _) => onDragging(false),
    feedback: FloatingName(name),
    childWhenDragging: Opacity(opacity: .4, child: child),
    child: child,
  );
}

/// A few words above the page.
class FloatingName extends StatelessWidget {
  const FloatingName(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Material(
    color: context.look.raised,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LookCorner.control),
      side: BorderSide(color: context.look.track),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: LookSpace.s,
      ),
      child: Text(
        text,
        style: context.words.bodyLarge!.copyWith(fontWeight: LookWeight.strong),
      ),
    ),
  );
}

/// The model of an agent, and that it can be changed.
class _Model extends StatelessWidget {
  const _Model(this.model);

  final String model;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(model, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      const SizedBox(width: 1),
      const Align(
        widthFactor: .7,
        child: Icon(Icons.expand_more_rounded, size: 17),
      ),
    ],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.model,
    required this.tooltip,
    required this.onPressed,
  });

  final String model, tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        textStyle: WidgetStateProperty.resolveWith(
          (s) => context.words.bodySmall!.copyWith(
            decoration: s.contains(WidgetState.hovered)
                ? TextDecoration.underline
                : TextDecoration.none,
          ),
        ),
      ),
      child: _Model(model),
    ),
  );
}
