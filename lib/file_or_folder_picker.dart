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
  _PickKind? _selectedKind;
  bool _isHovered = false;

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
      _selectedKind = kind;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final String? selected = _selected;
    const double radius = 12;

    final borderColor = _isHovered || selected != null
        ? colorScheme.primary
        : colorScheme.outline;

    final iconData = switch (_selectedKind) {
      .file => Icons.insert_drive_file_outlined,
      .folder => Icons.folder_outlined,
      null => Icons.upload_file_outlined,
    };

    return SizedBox.expand(
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(
          color: borderColor,
          radius: radius,
        ),
        child: Material(
          color: _isHovered
              ? colorScheme.primaryContainer.withValues(alpha: 0.25)
              : colorScheme.surfaceContainerLow,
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
                    color: _isHovered || selected != null
                        ? colorScheme.primary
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
                    const SizedBox(height: 4),
                    Text(
                      'Click to change',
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
