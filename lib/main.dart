import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: .fromSeed(
          seedColor: Colors.deepPurple,
          brightness: .light,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: .fromSeed(seedColor: Colors.deepPurple, brightness: .dark),
      ),
      themeMode: .system,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

enum _PickKind { file, folder }

class _HomePageState extends State<HomePage> {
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

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: .min,
          children: [
            ElevatedButton(
              onPressed: _promptAndPick,
              child: const Text('Pick file or folder'),
            ),
            if (selected != null) ...[
              const SizedBox(height: 16),
              Text(selected),
            ],
          ],
        ),
      ),
    );
  }
}
