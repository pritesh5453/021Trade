import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../trading/application/trading_controller.dart';
import '../application/appearance_controller.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _saving = false;

  Future<void> _apply(ThemeMode mode) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(appearanceProvider.notifier).setMode(mode);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Theme could not be saved. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appearanceProvider);
    final mode = appearance.value ?? ThemeMode.dark;
    final cash = ref.watch(
      tradingProvider.select((account) => account.value?.cash),
    );
    final colors = context.deskColors;
    return ListView(
      key: const PageStorageKey('profile'),
      padding: pageGutter.add(const EdgeInsets.only(top: 24, bottom: 20)),
      children: [
        Text('Profile', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 20),
        DeskCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: colors.selected,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: colors.gain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Paper account',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Available cash',
                      style: TextStyle(color: colors.muted),
                    ),
                  ),
                  Expanded(
                    child: NumberText(cash == null ? '—' : formatPaise(cash)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: _ThemeOption(
                label: 'Light',
                preview: DeskColors.light,
                icon: Icons.light_mode_outlined,
                selected: mode == ThemeMode.light,
                onTap: _saving || appearance.isLoading
                    ? null
                    : () => _apply(ThemeMode.light),
              ),
            ),
            Expanded(
              child: _ThemeOption(
                label: 'Dark',
                preview: DeskColors.dark,
                icon: Icons.dark_mode_outlined,
                selected: mode == ThemeMode.dark,
                onTap: _saving || appearance.isLoading
                    ? null
                    : () => _apply(ThemeMode.dark),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.preview,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final DeskColors preview;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return Semantics(
      label: label,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? colors.gain : colors.outline),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: Container(
                    height: 67,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: preview.background,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: preview.outline),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Icon(icon, size: 26, color: preview.text),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      size: 19,
                      color: selected ? colors.gain : colors.muted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
