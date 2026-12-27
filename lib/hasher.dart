import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

enum HashType {
  md5('MD5'),
  sha1('SHA-1'),
  sha224('SHA-224'),
  sha256('SHA-256'),
  sha384('SHA-384'),
  sha512('SHA-512'),
  sha512224('SHA-512/224'),
  sha512256('SHA-512/256');

  const HashType(this.label);

  final String label;

  crypto.Hash get algorithm => switch (this) {
    .md5 => crypto.md5,
    .sha1 => crypto.sha1,
    .sha224 => crypto.sha224,
    .sha256 => crypto.sha256,
    .sha384 => crypto.sha384,
    .sha512 => crypto.sha512,
    .sha512224 => crypto.sha512224,
    .sha512256 => crypto.sha512256,
  };
}

/// Computes the lowercase hex digest of a file or directory at [path]
/// using [hashType].
///
/// Directories are hashed deterministically by sorting entries by their
/// normalized relative paths and hashing entry types, paths, and file contents.
Future<String> hashPath(String path, HashType hashType) async {
  final algorithm = hashType.algorithm;
  final type = await FileSystemEntity.type(path);

  final digest = switch (type) {
    .file => await _hashFile(File(path), algorithm),
    .directory => await _hashDirectory(Directory(path), algorithm),
    _ => throw FileSystemException(
      'Path is not a regular file or directory',
      path,
    ),
  };

  return digest.toString();
}

Future<crypto.Digest> _hashFile(File file, crypto.Hash algorithm) {
  return algorithm.bind(file.openRead()).first;
}

Future<crypto.Digest> _hashDirectory(
  Directory root,
  crypto.Hash algorithm,
) async {
  final rootPath = _normalizeRoot(root.path);
  final entries = <_DirEntry>[];

  await for (final entity in root.list(recursive: true, followLinks: false)) {
    final relativePath = _relativePath(rootPath, entity.path);
    if (entity is Directory) {
      entries.add(_DirEntry(relativePath: relativePath, entity: entity));
    } else if (entity is File) {
      entries.add(_DirEntry(relativePath: relativePath, entity: entity));
    }
  }

  entries.sort((a, b) => a.relativePath.compareTo(b.relativePath));

  final digestSink = _DigestSink();
  final inputSink = algorithm.startChunkedConversion(digestSink);

  for (final entry in entries) {
    final pathBytes = utf8.encode(entry.relativePath);
    if (entry.entity case final File file) {
      inputSink.add(const [0x46]); // 'F'
      _addUint64(inputSink, pathBytes.length);
      inputSink.add(pathBytes);
      _addUint64(inputSink, await file.length());
      await for (final chunk in file.openRead()) {
        inputSink.add(chunk);
      }
    } else {
      inputSink.add(const [0x44]); // 'D'
      _addUint64(inputSink, pathBytes.length);
      inputSink.add(pathBytes);
    }
  }

  inputSink.close();
  return digestSink.digest;
}

String _normalizeRoot(String path) {
  var normalized = path.replaceAll('\\', '/');
  while (normalized.endsWith('/') && normalized.length > 1) {
    normalized = normalized.substring(0, normalized.length - 1);
  }
  return normalized;
}

String _relativePath(String normalizedRoot, String entityPath) {
  final normalizedEntity = entityPath.replaceAll('\\', '/');
  final prefix = normalizedRoot.endsWith('/')
      ? normalizedRoot
      : '$normalizedRoot/';
  if (normalizedEntity.startsWith(prefix)) {
    return normalizedEntity.substring(prefix.length);
  }
  return normalizedEntity;
}

void _addUint64(ByteConversionSink sink, int value) {
  final data = ByteData(8)..setUint64(0, value);
  sink.add(data.buffer.asUint8List());
}

class _DirEntry {
  const _DirEntry({required this.relativePath, required this.entity});

  final String relativePath;
  final FileSystemEntity entity;
}

class _DigestSink implements Sink<crypto.Digest> {
  crypto.Digest? _digest;

  crypto.Digest get digest => _digest!;

  @override
  void add(crypto.Digest data) {
    _digest = data;
  }

  @override
  void close() {}
}
