import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../core/agents.dart';
import '../core/alcf_cli.dart';
import '../core/app_store.dart';
import '../core/profiles.dart';
import '../look/look.dart';
import 'parts.dart';

const kPluginsLabel = 'Include plugins & hooks (uses much more context)';

/// Shown while the ALCF Claude has no CLAUDE.md of its own (README:
/// "Share your Claude instructions").
const kSharedConfigHint =
    'To reuse your CLAUDE.md, commands and skills, link them in: see README';

/// Picks cluster and model, then runs the sandboxed `alcf-ai agent configure`.
Future<void> showConfigureDialog(
  BuildContext context,
  AppState state,
  Profile profile,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ConfigureDialog(state: state, profile: profile),
  );
}

class _ConfigureDialog extends StatefulWidget {
  const _ConfigureDialog({required this.state, required this.profile});
  final AppState state;
  final Profile profile;

  @override
  State<_ConfigureDialog> createState() => _ConfigureDialogState();
}

sealed class _Outcome {
  const _Outcome();
}

class _Message extends _Outcome {
  const _Message(this.text, {this.login = false});
  final String text;
  final bool login;
}

class _Touched extends _Outcome {
  const _Touched(this.paths);
  final List<String> paths;
}

class _ConfigureDialogState extends State<_ConfigureDialog> {
  AlcfCli get _alcf => widget.state.alcf!;
  bool get _isClaude => widget.profile.kind == AgentKind.claude;

  String _cluster = kClusters.first;
  List<AlcfModel> _models = [];
  Map<String, ModelStatus> _status = {};
  String? _model;
  bool _loading = true;
  bool _plugins = false;
  bool _busy = false;
  _Outcome? _outcome;

  String? _preferred;

  @override
  void initState() {
    super.initState();
    final c = widget.state.choiceFor(widget.profile);
    if (c != null && kClusters.contains(c.cluster)) {
      _cluster = c.cluster;
      _preferred = c.model;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final cluster = _cluster;
    final kind = _isClaude ? AgentKind.claude : null;
    final results = await Future.wait([
      _alcf.listModels(cluster, forAgent: kind),
      _alcf.modelStatus(cluster),
    ]);
    if (!mounted || cluster != _cluster) return;
    final models = results[0] as List<AlcfModel>;
    setState(() {
      _models = models;
      _status = results[1] as Map<String, ModelStatus>;
      _model =
          [_preferred, kDefaultModel, kDefaultModelTara].firstWhere(
            (id) => models.any((m) => m.id == id),
            orElse: () => null,
          ) ??
          (models.isEmpty ? null : models.first.id);
      _loading = false;
    });
  }

  Future<void> _submit() async {
    final model = _model;
    if (model == null) return;
    setState(() {
      _busy = true;
      _outcome = null;
    });
    final r = await _alcf.configure(
      widget.profile.kind,
      model: model,
      cluster: _cluster,
      includePlugins: _isClaude && _plugins,
      claudeModels: _isClaude ? [for (final m in _models) m.id] : null,
    );
    if (!mounted) return;
    if (r is ConfigureOk) {
      await widget.state.recordChoice(
        widget.profile,
        AgentChoice(_cluster, model),
      );
      await widget.state.refresh();
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() {
      _busy = false;
      _outcome = switch (r) {
        LoginNeeded() => const _Message(
          'ALCF login needed. Log in, then configure again.',
          login: true,
        ),
        ConfigureFailed(:final message) => _Message(message),
        RealConfigTouched(:final paths) => _Touched(paths),
        ConfigureOk() => null,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final small = context.words.bodySmall;
    return AlertDialog(
      title: Text('Configure ${agentAndPlace(widget.profile)}'),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Settings are written to the app folder, not to your own '
              '${widget.profile.kind.exe} setup.',
            ),
            const SizedBox(height: LookSpace.xl),
            Labelled(
              'Cluster',
              child: DropdownButtonFormField<String>(
                key: const ValueKey('cluster-dropdown'),
                initialValue: _cluster,
                style: context.words.bodyMedium,
                icon: const Icon(Icons.expand_more_rounded),
                items: [
                  for (final c in kClusters)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: _busy
                    ? null
                    : (c) {
                        if (c == null || c == _cluster) return;
                        setState(() => _cluster = c);
                        _load();
                      },
              ),
            ),
            const SizedBox(height: LookSpace.l),
            Labelled('Model', child: _modelField()),
            if (_isClaude) ...[
              const SizedBox(height: LookSpace.xs),
              Text(
                'Only models that speak the Anthropic API are listed. '
                'Default, Opus, Sonnet and Haiku in /model use this model; '
                'the other models listed here are added below them.',
                style: small,
              ),
              const SizedBox(height: LookSpace.m),
              CheckboxListTile(
                key: const ValueKey('plugins-box'),
                controlAffinity: ListTileControlAffinity.leading,
                value: _plugins,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _plugins = v ?? false),
                title: const Text(kPluginsLabel),
              ),
              if (!widget.state.sandbox.sharedConfigLinked) ...[
                const SizedBox(height: LookSpace.xs),
                Text(kSharedConfigHint, style: small),
              ],
            ],
            if (_outcome != null) ...[
              const SizedBox(height: LookSpace.l),
              _OutcomeView(outcome: _outcome!),
            ],
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        if (_outcome case _Message(login: true))
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              widget.state.openLogin();
            },
            child: const Text('Log in'),
          ),
        FilledButton(
          key: const ValueKey('configure-submit'),
          onPressed: (_busy || _loading || _model == null) ? null : _submit,
          child: Text(_busy ? 'Configuring…' : 'Configure'),
        ),
      ],
    );
  }

  Widget _modelField() {
    if (_loading) {
      return InputDecorator(
        decoration: const InputDecoration(),
        child: Text(
          'Loading models from $_cluster…',
          style: context.words.bodyMedium!.copyWith(color: context.look.muted),
        ),
      );
    }
    if (_models.isEmpty) {
      return Said(
        'No models found on $_cluster. Check your ALCF login, or pick '
        'another cluster.',
        warning: true,
      );
    }
    // Keyed by cluster: a form field reads initialValue only once, so a new
    // cluster needs a new field or it keeps showing the old model.
    return KeyedSubtree(
      key: ValueKey('models-$_cluster'),
      child: DropdownButtonFormField<String>(
        key: const ValueKey('model-dropdown'),
        initialValue: _model,
        isExpanded: true,
        style: context.words.bodyMedium,
        icon: const Icon(Icons.expand_more_rounded),
        items: [
          for (final m in _models)
            DropdownMenuItem(
              value: m.id,
              child: Row(
                children: [
                  Expanded(child: Text(m.id, overflow: TextOverflow.ellipsis)),
                  _StatusLabel(_status[m.id] ?? ModelStatus.unknown),
                ],
              ),
            ),
        ],
        onChanged: _busy ? null : (v) => setState(() => _model = v),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel(this.status);
  final ModelStatus status;

  @override
  Widget build(BuildContext context) {
    final look = context.look;
    final (text, color) = switch (status) {
      ModelStatus.running => ('running', look.good),
      ModelStatus.queued => ('queued', look.warning),
      ModelStatus.offline => ('offline', look.muted),
      ModelStatus.unknown => ('', look.muted),
    };
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: LookSpace.m),
      child: Text(text, style: context.words.bodySmall!.copyWith(color: color)),
    );
  }
}

class _OutcomeView extends StatelessWidget {
  const _OutcomeView({required this.outcome});
  final _Outcome outcome;

  @override
  Widget build(BuildContext context) => switch (outcome) {
    _Message(:final text) => Said(text, warning: true),
    _Touched(:final paths) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Said(
          'Stopped: alcf-ai changed your own config. For each file below, '
          'a .bak.* copy sits next to it: restore it.',
        ),
        const SizedBox(height: LookSpace.s),
        for (final p in paths)
          Text(
            p,
            style: context.words.bodySmall!.copyWith(
              color: context.look.bad,
              fontFamily: lookFontCode,
            ),
          ),
      ],
    ),
  };
}
