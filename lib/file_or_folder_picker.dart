import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

enum _PickKind { file, folder }

class FileOrFolderPicker extends StatefulWidget {
  const FileOrFolderPicker({super.key});

  @override
  State<FileOrFolderPicker> createState() => _FileOrFolderPickerState();
}

class _FileOrFolderPickerState extends State<FileOrFolderPicker> {
  String? _selected;

  Future<void> _promptAndPick() async {
    final kind = await showDialog<_PickKind>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        actionsAlignment: .center,
        actionsPadding: const EdgeInsets.all(24),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _PickKind.file),
            child: const Text('File'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _PickKind.folder),
            child: const Text('Folder'),
          ),
        ],
      ),
    );

    if (!mounted || kind == null) return;

    final String? selection = switch (kind) {
      .file => (await FilePicker.pickFile())?.name,
      .folder => switch (await FilePicker.pickDirectory()) {
        final dir? => dir.scheme == 'file' ? dir.toFilePath() : dir.toString(),
        null => null,
      },
    };

    if (!mounted || selection == null) return;

    setState(() {
      _selected = selection;
    });
  }

  @override
  Widget build(BuildContext context) {
    final String? selected = _selected;

    return Column(
      mainAxisSize: .min,
      children: [
        ElevatedButton(
          onPressed: _promptAndPick,
          child: const Text('Pick file or folder'),
        ),
        if (selected != null) ...[const SizedBox(height: 16), Text(selected)],
      ],
    );
  }
}
