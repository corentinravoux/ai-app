import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../look/look.dart';
import 'parts.dart';

typedef PickFolder = Future<String?> Function();

Future<String?> pickFolderWithPortal() => getDirectoryPath();

/// Asks for the working folder; returns it, or null when cancelled.
Future<String?> showNewSessionDialog(
  BuildContext context,
  String label,
  String defaultCwd, {
  List<String> recent = const [],
  String? warning,
  PickFolder? pickFolder,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NewSessionDialog(
      label: label,
      defaultCwd: defaultCwd,
      recent: recent,
      warning: warning,
      pickFolder: pickFolder ?? pickFolderWithPortal,
    ),
  );
}

class _NewSessionDialog extends StatefulWidget {
  const _NewSessionDialog({
    required this.label,
    required this.defaultCwd,
    required this.recent,
    required this.warning,
    required this.pickFolder,
  });
  final String label;
  final String defaultCwd;
  final List<String> recent;
  final String? warning;
  final PickFolder pickFolder;

  @override
  State<_NewSessionDialog> createState() => _NewSessionDialogState();
}

class _NewSessionDialogState extends State<_NewSessionDialog> {
  late final _ctrl = TextEditingController(text: widget.defaultCwd);
  String? _error;

  void _set(String path) => setState(() {
    _ctrl.text = path;
    _error = null;
  });

  Future<void> _browse() async {
    final p = await widget.pickFolder();
    if (p != null && mounted) _set(p);
  }

  void _start() {
    final path = _ctrl.text.trim();
    if (!Directory(path).existsSync()) {
      setState(() => _error = 'This folder does not exist.');
      return;
    }
    Navigator.pop(context, path);
  }

  @override
  Widget build(BuildContext context) {
    final recent = widget.recent
        .where((r) => Directory(r).existsSync())
        .toList(growable: false);
    return AlertDialog(
      title: Text('New session: ${widget.label}'),
      scrollable: true,
      content: SizedBox(
        width: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.warning != null) ...[
              Said(widget.warning!, warning: true),
              const SizedBox(height: LookSpace.l),
            ],
            Labelled(
              'Working folder',
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      autofocus: true,
                      onSubmitted: (_) => _start(),
                      style: context.words.bodyMedium,
                      decoration: InputDecoration(errorText: _error),
                    ),
                  ),
                  const SizedBox(width: LookSpace.s),
                  ElevatedButton(
                    onPressed: _browse,
                    child: const Text('Browse'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: LookSpace.xs),
            Text(
              'The agent starts in this folder and works on its files.',
              style: context.words.bodySmall,
            ),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: LookSpace.xl),
              Text('Recent folders', style: context.words.bodySmall),
              const SizedBox(height: LookSpace.xs),
              for (var i = 0; i < recent.length; i++)
                Padding(
                  // The grey of a row goes past its words.
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: LookRow(
                    key: ValueKey('recent-$i'),
                    onTap: () => _set(recent[i]),
                    child: Container(
                      height: LookSize.controlSmall,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        recent[i],
                        overflow: TextOverflow.ellipsis,
                        style: context.words.bodyMedium,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _start, child: const Text('Start')),
      ],
    );
  }
}
