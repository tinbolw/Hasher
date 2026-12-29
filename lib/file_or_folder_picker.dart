import 'dart:async';
import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'hasher.dart';

enum _PickKind { file, folder }

class FileOrFolderPicker extends StatefulWidget {
  const FileOrFolderPicker({
    super.key,
    required this.hashType,
    this.isMatch,
    this.onHashChanged,
  });

  final HashType hashType;
  final bool? isMatch;
  final ValueChanged<String?>? onHashChanged;

  @override
  State<FileOrFolderPicker> createState() => _FileOrFolderPickerState();
}

class _FileOrFolderPickerState extends State<FileOrFolderPicker> {
  String? _selected;
  _PickKind? _selectedKind;
  String? _hash;
  String? _hashError;
  bool _isHashing = false;
  int _hashRequestId = 0;
  bool _isCopied = false;
  Timer? _copiedTimer;
  bool _isHovered = false;
  bool _isDragging = false;
  bool _isDialogOpen = false;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(FileOrFolderPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = _selected;
    if (oldWidget.hashType != widget.hashType && selected != null) {
      _computeHash(selected, notifyParentStart: false);
    }
  }

  Future<void> _computeHash(
    String path, {
    bool notifyParentStart = true,
  }) async {
    final requestId = ++_hashRequestId;
    _copiedTimer?.cancel();
    setState(() {
      _isHashing = true;
      _hash = null;
      _hashError = null;
      _isCopied = false;
    });
    if (notifyParentStart) {
      widget.onHashChanged?.call(null);
    }

    try {
      final digest = await hashPath(path, widget.hashType);
      if (!mounted || requestId != _hashRequestId) return;
      setState(() {
        _hash = digest;
        _isHashing = false;
      });
      widget.onHashChanged?.call(digest);
    } catch (error) {
      if (!mounted || requestId != _hashRequestId) return;
      setState(() {
        _hashError = 'Failed to compute hash: $error';
        _isHashing = false;
      });
      widget.onHashChanged?.call(null);
    }
  }

  Future<void> _copyHash() async {
    final hash = _hash;
    if (hash == null) return;
    await Clipboard.setData(ClipboardData(text: hash));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _isCopied = true);
    _copiedTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  Future<void> _promptAndPick() async {
    setState(() => _isDialogOpen = true);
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

    if (!mounted) return;
    setState(() => _isDialogOpen = false);

    if (kind == null) return;

    final String? selection = switch (kind) {
      .file => switch (await FilePicker.pickFile()) {
        final file? => file.path ?? file.name,
        null => null,
      },
      .folder => switch (await FilePicker.pickDirectory()) {
        final dir? => dir.scheme == 'file' ? dir.toFilePath() : dir.toString(),
        null => null,
      },
    };

    if (!mounted || selection == null) return;

    setState(() {
      _selected = selection;
      _selectedKind = kind;
    });
    _computeHash(selection);
  }

  void _onDragDone(DropDoneDetails details) {
    if (details.files.isEmpty) return;

    final item = details.files.first;
    final isDirectory =
        item is DropItemDirectory ||
        (item.path.isNotEmpty && FileSystemEntity.isDirectorySync(item.path));

    final selection = item.path.isNotEmpty ? item.path : item.name;
    final _PickKind kind = isDirectory ? .folder : .file;

    setState(() {
      _selected = selection;
      _selectedKind = kind;
      _isDragging = false;
    });
    _computeHash(selection);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == .dark;
    final String? selected = _selected;
    const double radius = 12;

    final isActive = _isDragging || _isHovered || selected != null;
    final matchColor = isDark ? Colors.green.shade400 : Colors.green.shade700;
    final (accentColor, backgroundColor) = _isDragging
        ? (
            colorScheme.primary,
            colorScheme.primaryContainer.withValues(alpha: 0.35),
          )
        : switch (widget.isMatch) {
            true => (
              matchColor,
              Colors.green.withValues(alpha: _isHovered ? 0.18 : 0.12),
            ),
            false => (
              colorScheme.error,
              colorScheme.errorContainer.withValues(
                alpha: _isHovered ? 0.45 : 0.3,
              ),
            ),
            null => (
              isActive ? colorScheme.primary : colorScheme.outline,
              _isHovered
                  ? colorScheme.primaryContainer.withValues(alpha: 0.25)
                  : colorScheme.surfaceContainerLow,
            ),
          };
    final borderColor = accentColor;

    final iconData = _isDragging
        ? Icons.file_download_outlined
        : switch (_selectedKind) {
            .file => Icons.insert_drive_file_outlined,
            .folder => Icons.folder_outlined,
            null => Icons.upload_file_outlined,
          };

    return DropTarget(
      enable: !_isDialogOpen,
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: _onDragDone,
      child: SizedBox.expand(
        child: CustomPaint(
          foregroundPainter: _DashedBorderPainter(
            color: borderColor,
            radius: radius,
          ),
          child: Material(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(radius),
            clipBehavior: .antiAlias,
            child: InkWell(
              onTap: _promptAndPick,
              onHover: (hovering) => setState(() => _isHovered = hovering),
              borderRadius: BorderRadius.circular(radius),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: .center,
                  children: [
                    Icon(
                      iconData,
                      size: 32,
                      color: isActive || widget.isMatch != null
                          ? accentColor
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    if (selected == null) ...[
                      Text(
                        'Drop file or folder',
                        style: theme.textTheme.titleSmall,
                        textAlign: .center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'or click to browse',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: .center,
                      ),
                    ] else ...[
                      Text(
                        selected,
                        style: theme.textTheme.bodyMedium,
                        textAlign: .center,
                        maxLines: 2,
                        overflow: .ellipsis,
                      ),
                      const SizedBox(height: 8),
                      if (_isHashing)
                        Text(
                          'Hashing...',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: .center,
                        )
                      else if (_hashError != null)
                        Text(
                          _hashError!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                          textAlign: .center,
                          maxLines: 2,
                          overflow: .ellipsis,
                        )
                      else if (_hash != null)
                        Tooltip(
                          message: _isCopied ? 'Copied!' : 'Copy hash',
                          child: Material(
                            color: colorScheme.surfaceContainerHighest,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                              side: BorderSide(
                                color: colorScheme.outlineVariant,
                              ),
                            ),
                            clipBehavior: .antiAlias,
                            child: InkWell(
                              onTap: _copyHash,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: .min,
                                  spacing: 6,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _hash!,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontFamily: 'monospace',
                                              fontFamilyFallback: const [
                                                'Consolas',
                                                'Menlo',
                                                'DejaVu Sans Mono',
                                                'Courier New',
                                              ],
                                              color: colorScheme.onSurface,
                                            ),
                                        textAlign: .center,
                                      ),
                                    ),
                                    Icon(
                                      _isCopied
                                          ? Icons.check
                                          : Icons.copy_outlined,
                                      size: 14,
                                      color: _isCopied
                                          ? matchColor
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        'Click or drop to change',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: .center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  static const double strokeWidth = 1.5;
  static const double dashLength = 6;
  static const double gapLength = 4;

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = .stroke
      ..strokeWidth = strokeWidth;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0.0, metric.length);
        dashed.addPath(metric.extractPath(distance, end), Offset.zero);
        distance += dashLength + gapLength;
      }
    }

    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
