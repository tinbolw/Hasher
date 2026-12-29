import 'package:material_ui/material_ui.dart';

import 'file_or_folder_picker.dart';
import 'hasher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = .system;

  void _toggleTheme() {
    setState(() {
      final isDark = switch (_themeMode) {
        .dark => true,
        .light => false,
        .system =>
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              .dark,
      };
      _themeMode = isDark ? .light : .dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hasher',
      theme: ThemeData(
        colorScheme: .fromSeed(
          seedColor: Colors.deepPurple,
          brightness: .light,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: .fromSeed(seedColor: Colors.deepPurple, brightness: .dark),
      ),
      themeMode: _themeMode,
      home: HomePage(onToggleTheme: _toggleTheme),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onToggleTheme});

  final VoidCallback onToggleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  HashType _hashType = .sha256;
  String? _leftHash;
  String? _rightHash;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == .dark;
    final bool? isMatch = _leftHash != null && _rightHash != null
        ? _leftHash == _rightHash
        : null;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        actionsPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: DropdownButtonHideUnderline(
          child: DropdownButton<HashType>(
            value: _hashType,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            borderRadius: BorderRadius.circular(8),
            items: [
              for (final type in HashType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: (value) {
              if (value == null || value == _hashType) return;
              setState(() {
                _hashType = value;
                _leftHash = null;
                _rightHash = null;
              });
            },
          ),
        ),
        actions: [
          IconButton(
            onPressed: widget.onToggleTheme,
            tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Row(
          crossAxisAlignment: .stretch,
          spacing: 4,
          children: [
            Expanded(
              child: FileOrFolderPicker(
                hashType: _hashType,
                isMatch: isMatch,
                onHashChanged: (hash) => setState(() => _leftHash = hash),
              ),
            ),
            Expanded(
              child: FileOrFolderPicker(
                hashType: _hashType,
                isMatch: isMatch,
                onHashChanged: (hash) => setState(() => _rightHash = hash),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
