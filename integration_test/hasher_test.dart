import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hasher/file_or_folder_picker.dart';
import 'package:hasher/hasher.dart';
import 'package:hasher/main.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_file_picker_platform.dart';

const _helloHashes = <HashType, String>{
  .md5: '5d41402abc4b2a76b9719d911017c592',
  .sha1: 'aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d',
  .sha224: 'ea09ae9cc6768c50fcee903ed054556e5bfc8347907f12598aa24193',
  .sha256: '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
  .sha384:
      '59e1748777448c69de6b800d7a33bbfb9ff1b463e44354c3553bcdb9c666fa90'
      '125a3c79f90397bdf5f6a13de828684f',
  .sha512:
      '9b71d224bd62f3785d96d46ad3ea3d73319bfbc2890caadae2dff72519673ca7'
      '2323c3d99ba5c11d7c7acc6e14b8c5da0c4663475c2e5c3adef46f73bcdec043',
  .sha512224: 'fe8509ed1fb7dcefc27e6ac1a80eddbec4cb3d2c6fe565244374061c',
  .sha512256:
      'e30d87cfa2a75db545eac4d61baf970366a8357c7f72fa95b52d0accb698f13a',
};

const _worldHashes = <HashType, String>{
  .md5: '7d793037a0760186574b0282f2f435e7',
  .sha1: '7c211433f02071597741e6ff5a8ea34789abbf43',
  .sha224: '06d2dbdb71973e31e4f1df3d7001fa7de268aa72fcb1f6f9ea37e0e5',
  .sha256: '486ea46224d1bb4fb680f34f7c9ad96a8f24ec88be73ea8e5a6c65260e9cb8a7',
  .sha384:
      'a4d102bb2a39b6f1d9e481ef1a16b8948a0df2b594fd031bad6f201fbd6b0656'
      '846a6e58a30aa57ff34d912e7d3ea185',
  .sha512:
      '11853df40f4b2b919d3815f64792e58d08663767a494bcbb38c0b2389d9140bb'
      'b170281b4a847be7757bde12c9cd0054ce3652d0ad3a1a0c92babb69798246ee',
  .sha512224: '4fc187a8ac275771f3f5d4ea04ba2b1460874a720c63d96cc4d043c1',
  .sha512256:
      'b8007fc640bef3e2f10ea7ad9681f6fdbd132887406960f365452ba0a15e65e2',
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late FilePickerPlatform originalPlatform;
  late FakeFilePickerPlatform fakePicker;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hasher_integration_');
    originalPlatform = FilePickerPlatform.instance;
    fakePicker = FakeFilePickerPlatform();
    FilePickerPlatform.instance = fakePicker;
  });

  tearDown(() async {
    FilePickerPlatform.instance = originalPlatform;
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('compares two matching and mismatching files end-to-end', (
    tester,
  ) async {
    expect(_helloHashes.keys, containsAll(HashType.values));
    expect(_worldHashes.keys, containsAll(HashType.values));

    final sep = Platform.pathSeparator;
    final fileA = File('${tempDir.path}${sep}a.txt')
      ..writeAsStringSync('hello');
    final fileB = File('${tempDir.path}${sep}b.txt')
      ..writeAsStringSync('hello');
    final fileC = File('${tempDir.path}${sep}c.txt')
      ..writeAsStringSync('world');

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final pickers = find.byType(FileOrFolderPicker);
    expect(pickers, findsNWidgets(2));
    final matchColor = _matchColor(tester, pickers.at(0));
    final errorColor = _errorColor(tester, pickers.at(0));

    // Pick matching files for both sides and verify all algorithms.
    fakePicker.queueFile(fileA);
    await _pickIn(tester, pickers.at(0), 'File');
    await _pumpUntilFound(tester, find.text(fileA.path));

    fakePicker.queueFile(fileB);
    await _pickIn(tester, pickers.at(1), 'File');
    await _pumpUntilFound(tester, find.text(fileB.path));

    await _verifyAllAlgorithms(
      tester,
      pickers,
      expectedLeft: (type) async => _helloHashes[type]!,
      expectedRight: (type) async => _helloHashes[type]!,
      iconData: Icons.insert_drive_file_outlined,
      expectedColor: matchColor,
      shouldMatch: true,
    );

    // Replace the right file with a different file and verify all algorithms.
    fakePicker.queueFile(fileC);
    await _pickIn(tester, pickers.at(1), 'File');
    await _pumpUntilFound(tester, find.text(fileC.path));

    await _verifyAllAlgorithms(
      tester,
      pickers,
      expectedLeft: (type) async => _helloHashes[type]!,
      expectedRight: (type) async => _worldHashes[type]!,
      iconData: Icons.insert_drive_file_outlined,
      expectedColor: errorColor,
      shouldMatch: false,
    );
  });

  testWidgets('compares two matching and mismatching folders end-to-end', (
    tester,
  ) async {
    final sep = Platform.pathSeparator;
    final folderA = Directory('${tempDir.path}${sep}folder_a')..createSync();
    final folderB = Directory('${tempDir.path}${sep}folder_b')..createSync();
    final folderC = Directory('${tempDir.path}${sep}folder_c')..createSync();

    File('${folderA.path}${sep}one.txt').writeAsStringSync('alpha');
    File('${folderA.path}${sep}two.txt').writeAsStringSync('beta');

    File('${folderB.path}${sep}one.txt').writeAsStringSync('alpha');
    File('${folderB.path}${sep}two.txt').writeAsStringSync('beta');

    File('${folderC.path}${sep}one.txt').writeAsStringSync('alpha');
    File('${folderC.path}${sep}two.txt').writeAsStringSync('gamma');

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final pickers = find.byType(FileOrFolderPicker);
    expect(pickers, findsNWidgets(2));
    final matchColor = _matchColor(tester, pickers.at(0));
    final errorColor = _errorColor(tester, pickers.at(0));

    // Pick matching flat folders for both sides and verify all algorithms.
    fakePicker.queueDirectory(folderA);
    await _pickIn(tester, pickers.at(0), 'Folder');
    await _pumpUntilFound(tester, find.text(folderA.uri.toFilePath()));

    fakePicker.queueDirectory(folderB);
    await _pickIn(tester, pickers.at(1), 'Folder');
    await _pumpUntilFound(tester, find.text(folderB.uri.toFilePath()));

    await _verifyAllAlgorithms(
      tester,
      pickers,
      expectedLeft: (type) => hashPath(folderA.path, type),
      expectedRight: (type) => hashPath(folderB.path, type),
      iconData: Icons.folder_outlined,
      expectedColor: matchColor,
      shouldMatch: true,
    );

    // Replace the right folder with a different flat folder and verify all algorithms.
    fakePicker.queueDirectory(folderC);
    await _pickIn(tester, pickers.at(1), 'Folder');
    await _pumpUntilFound(tester, find.text(folderC.uri.toFilePath()));

    await _verifyAllAlgorithms(
      tester,
      pickers,
      expectedLeft: (type) => hashPath(folderA.path, type),
      expectedRight: (type) => hashPath(folderC.path, type),
      iconData: Icons.folder_outlined,
      expectedColor: errorColor,
      shouldMatch: false,
    );
  });

  testWidgets('compares folders with mixed files and nested subdirectories', (
    tester,
  ) async {
    final sep = Platform.pathSeparator;
    final folderA = Directory('${tempDir.path}${sep}nested_a')..createSync();
    final folderB = Directory('${tempDir.path}${sep}nested_b')..createSync();
    final folderC = Directory('${tempDir.path}${sep}nested_c')..createSync();
    final folderD = Directory('${tempDir.path}${sep}nested_d')..createSync();

    _populateNestedTree(folderA, leafContent: 'leaf');
    _populateNestedTree(folderB, leafContent: 'leaf');
    _populateNestedTree(folderC, leafContent: 'different leaf');
    _populateNestedTree(folderD, leafContent: 'leaf', includeExtraEmpty: true);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final pickers = find.byType(FileOrFolderPicker);
    expect(pickers, findsNWidgets(2));
    final matchColor = _matchColor(tester, pickers.at(0));
    final errorColor = _errorColor(tester, pickers.at(0));

    // Pick matching nested folders for both sides and verify all algorithms.
    fakePicker.queueDirectory(folderA);
    await _pickIn(tester, pickers.at(0), 'Folder');
    await _pumpUntilFound(tester, find.text(folderA.uri.toFilePath()));

    fakePicker.queueDirectory(folderB);
    await _pickIn(tester, pickers.at(1), 'Folder');
    await _pumpUntilFound(tester, find.text(folderB.uri.toFilePath()));

    await _verifyAllAlgorithms(
      tester,
      pickers,
      expectedLeft: (type) => hashPath(folderA.path, type),
      expectedRight: (type) => hashPath(folderB.path, type),
      iconData: Icons.folder_outlined,
      expectedColor: matchColor,
      shouldMatch: true,
    );

    // Replace the right folder with one differing only in a deeply nested file.
    fakePicker.queueDirectory(folderC);
    await _pickIn(tester, pickers.at(1), 'Folder');
    await _pumpUntilFound(tester, find.text(folderC.uri.toFilePath()));

    await _verifyAllAlgorithms(
      tester,
      pickers,
      expectedLeft: (type) => hashPath(folderA.path, type),
      expectedRight: (type) => hashPath(folderC.path, type),
      iconData: Icons.folder_outlined,
      expectedColor: errorColor,
      shouldMatch: false,
    );

    // Replace the right folder with one differing only by an extra empty nested folder.
    fakePicker.queueDirectory(folderD);
    await _pickIn(tester, pickers.at(1), 'Folder');
    await _pumpUntilFound(tester, find.text(folderD.uri.toFilePath()));

    await _verifyAllAlgorithms(
      tester,
      pickers,
      expectedLeft: (type) => hashPath(folderA.path, type),
      expectedRight: (type) => hashPath(folderD.path, type),
      iconData: Icons.folder_outlined,
      expectedColor: errorColor,
      shouldMatch: false,
    );
  });
}

void _populateNestedTree(
  Directory root, {
  required String leafContent,
  bool includeExtraEmpty = false,
}) {
  final sep = Platform.pathSeparator;
  File('${root.path}${sep}top.txt').writeAsStringSync('top');

  final sub1 = Directory('${root.path}${sep}sub1')..createSync();
  File('${sub1.path}${sep}mid.txt').writeAsStringSync('mid');

  final sub3 = Directory('${sub1.path}${sep}sub2${sep}sub3')
    ..createSync(recursive: true);
  File('${sub3.path}${sep}leaf.txt').writeAsStringSync(leafContent);

  Directory('${root.path}${sep}empty_dir${sep}nested_empty')
      .createSync(recursive: true);

  if (includeExtraEmpty) {
    Directory('${sub3.path}${sep}extra_empty').createSync();
  }
}

Future<void> _verifyAllAlgorithms(
  WidgetTester tester,
  Finder pickers, {
  required Future<String> Function(HashType type) expectedLeft,
  required Future<String> Function(HashType type) expectedRight,
  required IconData iconData,
  required Color expectedColor,
  required bool shouldMatch,
}) async {
  for (final type in HashType.values) {
    final dropdown = tester.widget<DropdownButton<HashType>>(
      find.byType(DropdownButton<HashType>),
    );
    if (dropdown.value != type) {
      await tester.tap(find.byType(DropdownButton<HashType>));
      await tester.pumpAndSettle();
      final itemFinder = find.text(type.label).last;
      await tester.ensureVisible(itemFinder);
      await tester.pumpAndSettle();
      await tester.tap(itemFinder);
    }

    final leftDigest = await expectedLeft(type);
    final rightDigest = await expectedRight(type);
    if (shouldMatch) {
      expect(leftDigest, rightDigest, reason: type.label);
      await _pumpUntilFound(tester, find.text(leftDigest), minCount: 2);
    } else {
      expect(leftDigest, isNot(rightDigest), reason: type.label);
      await _pumpUntilFound(tester, find.text(leftDigest));
      await _pumpUntilFound(tester, find.text(rightDigest));
    }

    _expectHashEquality(tester, pickers, shouldMatch: shouldMatch);
    expect(
      _pickerIconColor(tester, pickers.at(0), iconData),
      expectedColor,
      reason: type.label,
    );
    expect(
      _pickerIconColor(tester, pickers.at(1), iconData),
      expectedColor,
      reason: type.label,
    );
  }
}

Future<void> _pickIn(
  WidgetTester tester,
  Finder picker,
  String kindLabel,
) async {
  // Tap near the top of the box so replacing an existing selection doesn't hit
  // the centered click-to-copy hash pill.
  final target = tester.getRect(picker).topCenter + const Offset(0, 24);
  await tester.tapAt(target);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, kindLabel));
  await tester.pumpAndSettle();
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int minCount = 1,
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 50));
    if (tester.widgetList(finder).length >= minCount) {
      return;
    }
  }
  expect(finder, findsAtLeastNWidgets(minCount));
}

Color _matchColor(WidgetTester tester, Finder picker) {
  return Theme.of(tester.element(picker)).brightness == .dark
      ? Colors.green.shade400
      : Colors.green.shade700;
}

Color _errorColor(WidgetTester tester, Finder picker) {
  return Theme.of(tester.element(picker)).colorScheme.error;
}

Color? _pickerIconColor(WidgetTester tester, Finder picker, IconData iconData) {
  final icon = tester.widget<Icon>(
    find.descendant(of: picker, matching: find.byIcon(iconData)),
  );
  return icon.color;
}

String? _pickerHashText(WidgetTester tester, Finder picker) {
  final text = tester.widget<Text>(
    find.descendant(
      of: picker,
      matching: find.byWidgetPredicate(
        (widget) => widget is Text && widget.style?.fontFamily == 'monospace',
      ),
    ),
  );
  return text.data;
}

void _expectHashEquality(
  WidgetTester tester,
  Finder pickers, {
  required bool shouldMatch,
}) {
  final leftHash = _pickerHashText(tester, pickers.at(0));
  final rightHash = _pickerHashText(tester, pickers.at(1));
  expect(leftHash, isNotNull);
  expect(rightHash, isNotNull);
  expect(leftHash, shouldMatch ? equals(rightHash) : isNot(equals(rightHash)));
}
