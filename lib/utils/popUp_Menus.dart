// ignore_for_file: file_names

import 'package:flutter/material.dart';

import '../app/theme.dart';

class DeskMenuOption<T> {
  const DeskMenuOption(
    this.value, {
    required this.label,
    required this.icon,
    this.enabled = true,
    this.destructive = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final bool enabled;
  final bool destructive;
}

class DeskOptionsMenu<T> extends StatelessWidget {
  const DeskOptionsMenu({
    required this.tooltip,
    required this.options,
    required this.onSelected,
    this.selectedValue,
    this.child,
    super.key,
  });

  final String tooltip;
  final List<DeskMenuOption<T>> options;
  final ValueChanged<T> onSelected;
  final T? selectedValue;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      onSelected: onSelected,
      constraints: const BoxConstraints(minWidth: 216, maxWidth: 280),
      offset: const Offset(0, 5),
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(12),
      style: IconButton.styleFrom(
        foregroundColor: colors.muted,
        backgroundColor: colors.surface,
        side: BorderSide(color: colors.outline),
        visualDensity: VisualDensity.compact,
      ),
      child: child,
      itemBuilder: (_) => [
        for (final (index, option) in options.indexed) ...[
          if (index > 0 && option.destructive)
            const PopupMenuDivider(height: 9, indent: 14, endIndent: 14),
          PopupMenuItem<T>(
            value: option.value,
            enabled: option.enabled,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: DeskOptionContent(
              label: option.label,
              icon: option.icon,
              enabled: option.enabled,
              destructive: option.destructive,
              selected: option.value == selectedValue,
            ),
          ),
        ],
      ],
    );
  }
}

class DeskOptionContent extends StatelessWidget {
  const DeskOptionContent({
    required this.label,
    required this.icon,
    this.description,
    this.selected = false,
    this.destructive = false,
    this.enabled = true,
    super.key,
  });

  final String label;
  final String? description;
  final IconData icon;
  final bool selected;
  final bool destructive;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final accent = !enabled
        ? colors.muted
        : destructive
        ? colors.loss
        : colors.blue;
    final labelColor = !enabled
        ? colors.muted
        : destructive || selected
        ? accent
        : colors.text;
    return Semantics(
      selected: selected ? true : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: selected ? .17 : .09),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 17, color: accent),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: labelColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (description case final detail?)
                    Text(
                      detail,
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_outline_rounded, size: 18, color: accent),
          ],
        ),
      ),
    );
  }
}
