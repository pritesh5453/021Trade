// ignore_for_file: file_names

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../screens/dashboard/market_data.dart';

const pageGutter = EdgeInsets.symmetric(horizontal: 20);
const contentWidth = 720.0;

class DeskSelectionChip extends StatelessWidget {
  const DeskSelectionChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: colors.surface,
      selectedColor: colors.blue,
      side: BorderSide(color: selected ? colors.blue : colors.outline),
      labelStyle: TextStyle(
        color: selected ? colors.onBlue : colors.text,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}

class ContentWidth extends StatelessWidget {
  const ContentWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: contentWidth),
      child: child,
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(
    this.title, {
    this.subtitle,
    this.titleAction,
    this.action,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? titleAction;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 5,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ),
                  ),
                  ?titleAction,
                ],
              ),
              if (subtitle case final label?)
                Text(label, style: TextStyle(color: context.deskColors.muted)),
            ],
          ),
        ),
        ?action,
      ],
    ),
  );
}

class DeskSearchField extends StatelessWidget {
  const DeskSearchField({
    required this.controller,
    required this.label,
    required this.onChanged,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.search_rounded),
      isDense: true,
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Clear search text',
              onPressed: () {
                controller.clear();
                onChanged('');
              },
              icon: const Icon(Icons.clear_rounded),
            ),
    ),
    onChanged: onChanged,
    onSubmitted: (_) => FocusScope.of(context).unfocus(),
  );
}

class DeskCard extends StatelessWidget {
  const DeskCard({required this.child, this.padding, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.deskColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: context.deskColors.outline),
    ),
    child: Padding(padding: padding ?? const EdgeInsets.all(16), child: child),
  );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => DeskCard(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
    child: SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.deskColors.elevated,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: context.deskColors.blue, size: 24),
          ),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.deskColors.muted),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

class LoadError extends StatelessWidget {
  const LoadError({required this.message, required this.retry, super.key});

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => EmptyPanel(
    icon: Icons.error_outline_rounded,
    title: 'Unable to load',
    message: message,
    action: OutlinedButton(onPressed: retry, child: const Text('Retry')),
  );
}

class StockMark extends StatelessWidget {
  const StockMark(this.stock, {this.size = 34, super.key});

  final Stock stock;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final tint = [
      colors.blue,
      colors.gain,
      colors == DeskColors.dark
          ? const Color(0xFFD2B3FF)
          : const Color(0xFF7E22CE),
    ][stock.index % 3];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(size / 3.1),
        ),
        child: Text(
          stock.initials,
          style: TextStyle(
            color: tint,
            fontSize: size * .33,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class NumberText extends StatelessWidget {
  const NumberText(
    this.value, {
    this.color,
    this.size = 14,
    this.weight = FontWeight.w700,
    this.alignment = Alignment.centerRight,
    super.key,
  });

  final String value;
  final Color? color;
  final double size;
  final FontWeight weight;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(
      value,
      maxLines: 1,
      style: TextStyle(
        fontSize: size,
        color: color ?? context.deskColors.text,
        fontWeight: weight,
        fontFeatures: tabularFigures,
      ),
    ),
  );
}

class AccountSheet extends StatelessWidget {
  const AccountSheet({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: pageGutter.add(const EdgeInsets.only(bottom: 20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: context.deskColors.text),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}
