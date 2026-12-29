import 'package:material_ui/material_ui.dart';

class HashPill extends StatelessWidget {
  const HashPill({
    super.key,
    required this.text,
    this.textColor,
    this.onTap,
    this.trailing,
  });

  final String text;
  final Color? textColor;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: .min,
        spacing: 6,
        children: [
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontFamilyFallback: const [
                  'Consolas',
                  'Menlo',
                  'DejaVu Sans Mono',
                  'Courier New',
                ],
                color: textColor ?? colorScheme.onSurface,
              ),
              textAlign: .center,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          ?trailing,
        ],
      ),
    );

    return Material(
      color: colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: .antiAlias,
      child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
    );
  }
}
