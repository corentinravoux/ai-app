import 'package:flutter/material.dart';

import '../look/look.dart';

/// Lines of code in a dialog, to read and copy: the server log, the result of
/// a test, or the log tail of a failed start.
Future<void> showTextDialog(
  BuildContext context, {
  required String title,
  required Future<String> text,
}) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 720,
      height: 380,
      child: FutureBuilder<String>(
        future: text,
        builder: (context, snap) => snap.hasData
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: context.look.surface,
                  borderRadius: BorderRadius.circular(LookCorner.control),
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SingleChildScrollView(
                    reverse: true,
                    child: LookCode(snap.data!),
                  ),
                ),
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    ),
    actions: [
      ElevatedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
    ],
  ),
);
