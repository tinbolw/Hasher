import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hasher/hasher.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hasher_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('hashes a file accurately with all supported algorithms', () async {
    final file = File('${tempDir.path}/hello.txt');
    await file.writeAsString('hello');

    const expected = <HashType, String>{
      .md5: '5d41402abc4b2a76b9719d911017c592',
      .sha1: 'aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d',
      .sha224: 'ea09ae9cc6768c50fcee903ed054556e5bfc8347907f12598aa24193',
      .sha256:
          '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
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

    expect(expected.keys, containsAll(HashType.values));

    for (final entry in expected.entries) {
      expect(
        await hashPath(file.path, entry.key),
        entry.value,
        reason: entry.key.label,
      );
    }
  });

  test('hashes identical directories to the same value', () async {
    final dirA = Directory('${tempDir.path}/a');
    final dirB = Directory('${tempDir.path}/b');
    await Directory('${dirA.path}/sub').create(recursive: true);
    await Directory('${dirB.path}/sub').create(recursive: true);
    await File('${dirA.path}/one.txt').writeAsString('alpha');
    await File('${dirB.path}/one.txt').writeAsString('alpha');
    await File('${dirA.path}/sub/two.txt').writeAsString('beta');
    await File('${dirB.path}/sub/two.txt').writeAsString('beta');

    final hashA = await hashPath(dirA.path, .sha256);
    final hashB = await hashPath(dirB.path, .sha256);
    expect(hashA, hashB);

    await File('${dirB.path}/sub/two.txt').writeAsString('gamma');
    final hashBModified = await hashPath(dirB.path, .sha256);
    expect(hashBModified, isNot(hashA));
  });

  test('empty directory entries affect the directory hash', () async {
    final dirA = Directory('${tempDir.path}/empty_a')..createSync();
    final dirB = Directory('${tempDir.path}/empty_b')..createSync();
    Directory('${dirB.path}/nested').createSync();

    expect(
      await hashPath(dirA.path, .sha256),
      isNot(await hashPath(dirB.path, .sha256)),
    );
  });

  test('hidden folders affect the directory hash', () async {
    final dirA = Directory('${tempDir.path}/visible_a')..createSync();
    final dirB = Directory('${tempDir.path}/visible_b')..createSync();
    final baseHash = await hashPath(dirA.path, .sha256);

    final hiddenDir = Directory('${dirB.path}/.hidden')..createSync();
    final withEmptyHiddenHash = await hashPath(dirB.path, .sha256);
    expect(withEmptyHiddenHash, isNot(baseHash));

    await File('${hiddenDir.path}/secret.txt').writeAsString('secret');
    final withHiddenFileHash = await hashPath(dirB.path, .sha256);
    expect(withHiddenFileHash, isNot(withEmptyHiddenHash));
  });

  test('throws FileSystemException for missing path', () async {
    await expectLater(
      hashPath('${tempDir.path}/does_not_exist.txt', .sha256),
      throwsA(isA<FileSystemException>()),
    );
  });
}
