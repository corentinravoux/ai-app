import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../core/host_client.dart';
import '../core/hosts.dart';
import '../core/tunnel.dart';
import '../look/look.dart';
import 'log_dialog.dart';
import 'parts.dart';

/// One model host in the menu: what runs there, and start / switch / stop /
/// test / log.
class HostTile extends StatelessWidget {
  const HostTile({
    super.key,
    required this.state,
    required this.host,
    this.problem,
    this.onEdit,
  });

  final AppState state;
  final ModelHost host;

  /// What stops the agents although the model runs.
  final String? problem;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final id = host.id, look = context.look;
    final s = state.statusOfHost(id);
    final unreachable = state.unreachableReason(id);

    final (Color color, String line) = switch (s?.state) {
      null when unreachable != null => (look.bad, unreachable),
      null => (look.muted, 'Checking…'),
      ServerState.stopped => (look.ink, 'No model is running'),
      ServerState.loading => (
        look.ink,
        '${s!.label ?? s.recipe ?? 'A model'} is loading…',
      ),
      ServerState.ready => (
        look.ink,
        '${s!.label ?? s.recipe ?? 'A model'} is running',
      ),
      ServerState.foreign => (
        look.bad,
        'A llama-server not started by AI app is running there',
      ),
      ServerState.error => (
        look.bad,
        'The model failed to start: open the log',
      ),
    };

    String? room;
    if (s?.state == ServerState.ready && s!.ctx != null) {
      room = '${s.ctx! ~/ 1024}K window';
      if (s.gpuUsedMib != null && s.gpuTotalMib != null) {
        String gb(int mib) => (mib / 1024).toStringAsFixed(1);
        room += ', VRAM ${gb(s.gpuUsedMib!)} of ${gb(s.gpuTotalMib!)} GB';
      }
    }

    final tunnel = state.tunnelOf(id);
    final wrong =
        problem ??
        (host.isRemote && tunnel.phase != TunnelPhase.up && tunnel.error != null
            ? 'Tunnel: ${tunnel.error}'
            : null);

    final usable = s != null && s.state != ServerState.foreign;
    final running =
        s?.state == ServerState.ready || s?.state == ServerState.loading;
    final canStop = usable && (running || s.state == ServerState.error);

    // Only what can be done now is offered.
    final links = [
      if (canStop)
        TextButton(
          key: ValueKey('host-stop-$id'),
          onPressed: () => _stop(context),
          child: const Text('Stop model'),
        ),
      if (usable) _RecipeMenu(state: state, host: host),
      if (s?.state == ServerState.ready)
        Tooltip(
          message: 'Checks a tool call, the Claude API and the speed',
          child: TextButton(
            key: ValueKey('host-probe-$id'),
            onPressed: () => showTextDialog(
              context,
              title:
                  'Test of ${s!.label ?? s.recipe} on ${inSentence(host.label)}',
              text: state.probeText(id),
            ),
            child: const Text('Test'),
          ),
        ),
      if (s != null)
        TextButton(
          key: ValueKey('host-log-$id'),
          onPressed: () => showTextDialog(
            context,
            title: 'llama-server log on ${inSentence(host.label)}',
            text: state.logTail(id),
          ),
          child: const Text('Log'),
        ),
    ];

    return Column(
      key: ValueKey('host-$id'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MenuGroup(
          'New, on ${inSentence(host.label)}',
          end: onEdit == null
              ? null
              // The sign, not its square, ends where the words end.
              : Transform.translate(
                  offset: const Offset(6, 0),
                  child: IconButton(
                    key: ValueKey('host-edit-$id'),
                    tooltip: 'Edit or remove ${inSentence(host.label)}',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(LookSpace.m, 2, LookSpace.m, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line,
                style:
                    (color == look.bad
                            ? context.words.bodyMedium!
                            : context.words.bodyLarge!)
                        .copyWith(color: color, height: 1.3),
              ),
              if (room != null) Text(room, style: context.words.bodySmall),
              if (wrong != null && wrong != line)
                Text(
                  wrong,
                  style: context.words.bodySmall!.copyWith(
                    color: look.bad,
                    height: 1.3,
                  ),
                ),
              if (links.isNotEmpty) Wrap(spacing: LookSpace.m, children: links),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _stop(BuildContext context) async {
    final n = state.openTabsOn(host.id);
    if (n > 0 && !await _confirmLoss(context, state, host, n, 'Stop')) return;
    final err = await state.stopModel(host.id);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }
}

Future<bool> _confirmLoss(
  BuildContext context,
  AppState state,
  ModelHost host,
  int n,
  String action,
) async {
  final place = inSentence(host.label);
  final text = n == 1
      ? '1 open session uses $place. It will lose its model.'
      : '$n open sessions use $place. They will lose their model.';
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(action == 'Stop' ? 'Stop the model?' : 'Switch the model?'),
      content: Text(text),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

class _RecipeMenu extends StatefulWidget {
  const _RecipeMenu({required this.state, required this.host});

  final AppState state;
  final ModelHost host;

  @override
  State<_RecipeMenu> createState() => _RecipeMenuState();
}

class _RecipeMenuState extends State<_RecipeMenu> {
  AppState get state => widget.state;
  ModelHost get host => widget.host;

  bool get _switching {
    final s = state.statusOfHost(host.id);
    return s?.state == ServerState.ready || s?.state == ServerState.loading;
  }

  @override
  Widget build(BuildContext context) => TextButton(
    key: ValueKey('host-menu-${host.id}'),
    onPressed: _choose,
    child: Text(_switching ? 'Switch' : 'Start a model'),
  );

  /// Built when the menu opens, from the recipes known at that moment.
  List<PopupMenuEntry<String>> _items(BuildContext context) {
    final recipes = state.recipesOf(host.id);
    return [
      PopupMenuItem<String>(
        enabled: false,
        height: 32,
        child: Text(
          _switching ? 'Switch model' : 'Start',
          style: context.words.bodySmall,
        ),
      ),
      if (recipes.isEmpty)
        const PopupMenuItem<String>(
          enabled: false,
          height: LookSize.menuRow,
          child: Text('No recipes on this host: see docs/hosts.md'),
        ),
      for (final r in recipes)
        PopupMenuItem<String>(
          key: ValueKey('recipe-${r.name}'),
          value: r.name,
          height: LookSize.menuRow,
          enabled: r.modelPresent,
          child: r.modelPresent
              ? Text(r.label)
              : Tooltip(
                  message: 'model file missing on ${inSentence(host.label)}',
                  child: Text(r.label),
                ),
        ),
    ];
  }

  /// The menu on screen is built before the host is asked again: when its
  /// recipes changed, it is replaced by one showing the new list.
  Future<void> _choose() async {
    final before = _signature(state.recipesOf(host.id));
    var open = true, again = false;
    state.refreshRecipes(host.id).then((_) {
      if (!mounted || !open) return;
      if (_signature(state.recipesOf(host.id)) == before) return;
      again = true;
      // Close the menu (it completes with no value); never the page under it.
      Navigator.of(context).popUntil((r) => r is! PopupRoute);
    });
    var name = await _menu();
    open = false;
    if (again && mounted) name = await _menu();
    if (name != null && mounted) await _start(context, name);
  }

  Future<String?> _menu() async {
    final button = context.findRenderObject();
    final overlay = Navigator.of(context).overlay?.context.findRenderObject();
    if (button is! RenderBox || overlay is! RenderBox) return null;
    return showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(
            button.size.bottomLeft(Offset.zero),
            ancestor: overlay,
          ),
          button.localToGlobal(
            button.size.bottomRight(Offset.zero),
            ancestor: overlay,
          ),
        ),
        Offset.zero & overlay.size,
      ),
      items: _items(context),
    );
  }

  static String _signature(List<Recipe> rs) =>
      [for (final r in rs) '${r.name}|${r.label}|${r.modelPresent}'].join('\n');

  Future<void> _start(BuildContext context, String name) async {
    final n = state.openTabsOn(host.id);
    if (n > 0 && !await _confirmLoss(context, state, host, n, 'Switch')) {
      return;
    }
    final err = await state.startModel(host.id, name);
    if (err != null && context.mounted) {
      await showTextDialog(
        context,
        title: 'Could not start the model on ${inSentence(host.label)}',
        text: Future.value(err),
      );
    }
  }
}
