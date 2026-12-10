
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/money.dart';
import '../../utils/Shared_UI_widgets.dart';
import '../orders/trading_account.dart';
import 'app_preferences.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() =>
      _ProfileScreenState();
}

class _ProfileScreenState
    extends ConsumerState<ProfileScreen> {
  bool _saving = false;

  Future<void> _savePreferences({ThemeMode? themeMode, bool? hideBalance}) async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await ref
          .read(appPreferencesProvider.notifier)
          .save(themeMode: themeMode, hideBalance: hideBalance);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Preference could not be saved. Try again.',
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(appPreferencesProvider);
    final saved = preferences.value ?? const AppPreferences();
    final mode = saved.themeMode;

    final colors = context.deskColors;

    final disabled = _saving || preferences.isLoading;

    return ListView(
      key: const PageStorageKey('profile'),
      physics: const BouncingScrollPhysics(),
      padding: pageGutter.add(
        const EdgeInsets.only(
          top: 18,
          bottom: 30,
        ),
      ),
      children: [
        // ─────────────────────────────────────
        // PAGE HEADER
        // ─────────────────────────────────────

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Profile',
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Manage your account and preferences',
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.outline,
                ),
              ),
              child: Icon(
                Icons.manage_accounts_outlined,
                color: colors.blue,
                size: 23,
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // ─────────────────────────────────────
        // PROFILE INFORMATION
        // ─────────────────────────────────────

        const _ProfileHeader(),

        const SizedBox(height: 22),

        // ─────────────────────────────────────
        // WALLET CARD
        // ─────────────────────────────────────

        _WalletCard(
          hideBalance: saved.hideBalance,
          onToggleBalance: disabled
              ? null
              : () => _savePreferences(hideBalance: !saved.hideBalance),
        ),

        const SizedBox(height: 28),

        // ─────────────────────────────────────
        // APPEARANCE SETTINGS
        // ─────────────────────────────────────

        _ProfileSectionHeader(
          icon: Icons.palette_outlined,
          title: 'Appearance',
          subtitle: 'Choose a theme for the whole app',
          trailing: disabled
              ? SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.blue,
                  ),
                )
              : null,
        ),

        const SizedBox(height: 16),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: _ThemeOption(
                label: 'Light',
                description: 'Clean & bright',
                preview: DeskColors.light,
                icon: Icons.light_mode_outlined,
                selected: mode == ThemeMode.light,
                onTap: disabled
                    ? null
                    : () => _savePreferences(themeMode: ThemeMode.light),
              ),
            ),
            Expanded(
              child: _ThemeOption(
                label: 'Dark',
                description: 'Easy on the eyes',
                preview: DeskColors.dark,
                icon: Icons.dark_mode_outlined,
                selected: mode == ThemeMode.dark,
                onTap: disabled
                    ? null
                    : () => _savePreferences(themeMode: ThemeMode.dark),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        _SystemThemeOption(
          selected: mode == ThemeMode.system,
          onTap: disabled
              ? null
              : () => _savePreferences(themeMode: ThemeMode.system),
        ),

        const SizedBox(height: 28),

        // ─────────────────────────────────────
        // ACCOUNT INFORMATION
        // ─────────────────────────────────────

        const _ProfileSectionHeader(
          icon: Icons.shield_outlined,
          title: 'Account information',
          subtitle: 'Details about your trading account',
        ),

        const SizedBox(height: 14),

        const _AccountInformation(),

        const SizedBox(height: 26),

        // ─────────────────────────────────────
        // SIMULATION INFORMATION
        // ─────────────────────────────────────

        const _SimulationNotice(),

        const SizedBox(height: 30),

        // ─────────────────────────────────────
        // BRAND FOOTER
        // ─────────────────────────────────────

        const _ProfileFooter(),
      ],
    );
  }
}

// ════════════════════════════════════════════
// PROFILE HEADER
// ════════════════════════════════════════════

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return DeskCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF60A5FA),
                      Color(0xFF2563EB),
                      Color(0xFF1D4ED8),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.blue.withValues(
                        alpha: 0.20,
                      ),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text(
                  'PP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ),

              Positioned(
                bottom: -1,
                right: -1,
                child: Container(
                  width: 19,
                  height: 19,
                  decoration: BoxDecoration(
                    color: colors.gain,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.surface,
                      width: 3,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Pritesh Pawar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Personal trading account',
                  style: TextStyle(
                    color: colors.muted,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.blue.withValues(
                      alpha: 0.09,
                    ),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.science_outlined,
                        color: colors.blue,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Paper Trader',
                        style: TextStyle(
                          color: colors.blue,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════
// PREMIUM WALLET CARD
// ════════════════════════════════════════════

class _WalletCard extends ConsumerWidget {
  const _WalletCard({required this.hideBalance, required this.onToggleBalance});

  final bool hideBalance;
  final VoidCallback? onToggleBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cash = ref.watch(
      tradingProvider.select(
        (account) => account.value?.cash,
      ),
    );

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F2348),
            Color(0xFF163C87),
            Color(0xFF2563EB),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(
              alpha: 0.19,
            ),
            blurRadius: 24,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative circles

          Positioned(
            right: -65,
            top: -90,
            child: Container(
              width: 235,
              height: 235,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(
                  alpha: 0.045,
                ),
              ),
            ),
          ),

          Positioned(
            right: -35,
            bottom: -120,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(
                    alpha: 0.06,
                  ),
                  width: 35,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(21),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.13,
                        ),
                        borderRadius:
                            BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: 0.12,
                          ),
                        ),
                      ),
                      child: const Icon(
                        Icons
                            .account_balance_wallet_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),

                    const SizedBox(width: 11),

                    const Expanded(
                      child: Text(
                        'Trading wallet',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.11,
                        ),
                        borderRadius:
                            BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'VIRTUAL',
                        style: TextStyle(
                          color: Color(0xFFBFDBFE),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 23),

                Row(
                  children: [
                    Text(
                      'Available balance',
                      style: TextStyle(
                        color: Colors.white.withValues(
                          alpha: 0.72,
                        ),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(width: 6),

                    IconButton(
                      onPressed: onToggleBalance,
                      tooltip: hideBalance
                          ? 'Show balance across the app'
                          : 'Hide balance across the app',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        hideBalance
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white.withValues(
                          alpha: 0.72,
                        ),
                        size: 17,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 3),

                Align(
                  alignment: Alignment.centerLeft,
                  child: NumberText(
                    formatCashBalance(cash, hidden: hideBalance),
                    size: 31,
                    color: Colors.white,
                    weight: FontWeight.w800,
                    alignment: Alignment.centerLeft,
                  ),
                ),

                const SizedBox(height: 21),

                Divider(
                  color: Colors.white.withValues(
                    alpha: 0.13,
                  ),
                  height: 1,
                ),

                const SizedBox(height: 15),

                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF4ADE80),
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 7),

                    const Expanded(
                      child: Text(
                        'Paper trading funds',
                        style: TextStyle(
                          color: Color(0xFFDBEAFE),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    const Icon(
                      Icons.lock_outline_rounded,
                      color: Color(0xFFBFDBFE),
                      size: 14,
                    ),

                    const SizedBox(width: 5),

                    const Text(
                      'Simulated',
                      style: TextStyle(
                        color: Color(0xFFBFDBFE),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════
// SECTION HEADER
// ════════════════════════════════════════════

class _ProfileSectionHeader extends StatelessWidget {
  const _ProfileSectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.blue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: colors.blue,
            size: 21,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                subtitle,
                style: TextStyle(
                  color: colors.muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),

        ?trailing,
      ],
    );
  }
}

// ════════════════════════════════════════════
// LIGHT / DARK THEME OPTION
// ════════════════════════════════════════════

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.description,
    required this.preview,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String description;
  final DeskColors preview;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Semantics(
      label: '$label theme',
      checked: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          color: colors.surface,
          border: Border.all(
            color: selected
                ? colors.blue
                : colors.outline,
            width: selected ? 1.7 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: colors.blue.withValues(
                      alpha: 0.10,
                    ),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(19),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  _ThemePreview(preview: preview),

                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Icon(
                        icon,
                        color: selected
                            ? colors.blue
                            : colors.muted,
                        size: 19,
                      ),

                      const SizedBox(width: 7),

                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: colors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      AnimatedSwitcher(
                        duration: const Duration(
                          milliseconds: 180,
                        ),
                        child: Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked,
                          key: ValueKey(selected),
                          size: 20,
                          color: selected
                              ? colors.blue
                              : colors.muted,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 5),

                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 10,
                    ),
                  ),

                  const SizedBox(height: 3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════
// MINIATURE THEME PREVIEW
// ════════════════════════════════════════════

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({
    required this.preview,
  });

  final DeskColors preview;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: 112,
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: preview.background,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: preview.outline,
          ),
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,
          children: [
            // Mini app bar

            Row(
              children: [
                Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: preview.blue,
                    borderRadius:
                        BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.show_chart_rounded,
                    size: 9,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(width: 4),

                Container(
                  width: 35,
                  height: 5,
                  decoration: BoxDecoration(
                    color: preview.text,
                    borderRadius:
                        BorderRadius.circular(3),
                  ),
                ),

                const Spacer(),

                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: preview.blue.withValues(
                      alpha: 0.25,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Mini wallet card

            Container(
              height: 28,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    preview.blue,
                    const Color(0xFF1E40AF),
                  ],
                ),
                borderRadius:
                    BorderRadius.circular(5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 28,
                          height: 3,
                          color: Colors.white54,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 43,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Icon(
                    Icons.show_chart_rounded,
                    color: Colors.white70,
                    size: 21,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // Mini stock list

            Expanded(
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: preview.surface,
                  borderRadius:
                      BorderRadius.circular(5),
                  border: Border.all(
                    color: preview.outline,
                  ),
                ),
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    _PreviewStockRow(
                      preview: preview,
                      positive: true,
                    ),
                    _PreviewStockRow(
                      preview: preview,
                      positive: false,
                    ),
                    _PreviewStockRow(
                      preview: preview,
                      positive: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewStockRow extends StatelessWidget {
  const _PreviewStockRow({
    required this.preview,
    required this.positive,
  });

  final DeskColors preview;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final changeColor = preview.forChange(
      positive ? 1 : -1,
    );

    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: preview.blue.withValues(
              alpha: 0.15,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),

        const SizedBox(width: 4),

        Container(
          width: 23,
          height: 3,
          decoration: BoxDecoration(
            color: preview.text.withValues(
              alpha: 0.65,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),

        const Spacer(),

        Container(
          width: 19,
          height: 3,
          decoration: BoxDecoration(
            color: changeColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════
// SYSTEM THEME OPTION
// ════════════════════════════════════════════

class _SystemThemeOption extends StatelessWidget {
  const _SystemThemeOption({
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Semantics(
      label: 'System default theme',
      checked: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: BorderSide(
            color: selected
                ? colors.blue
                : colors.outline,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colors.blue.withValues(
                      alpha: 0.08,
                    ),
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.brightness_auto_outlined,
                    color: colors.blue,
                    size: 23,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'System default',
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        'Follow your device appearance',
                        style: TextStyle(
                          color: colors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),

                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  color: selected
                      ? colors.blue
                      : colors.muted,
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════
// ACCOUNT INFORMATION CARD
// ════════════════════════════════════════════

class _AccountInformation extends StatelessWidget {
  const _AccountInformation();

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return DeskCard(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 4,
      ),
      child: Column(
        children: [
          const _InformationRow(
            icon: Icons.person_outline_rounded,
            label: 'Account type',
            value: 'Paper Trading',
            iconColor: Color(0xFF2563EB),
          ),

          Divider(
            height: 1,
            color: colors.outline,
          ),

          const _InformationRow(
            icon: Icons.candlestick_chart_outlined,
            label: 'Market feed',
            value: 'Simulated',
            iconColor: Color(0xFF0891B2),
          ),

          Divider(
            height: 1,
            color: colors.outline,
          ),

          const _InformationRow(
            icon: Icons.currency_rupee_rounded,
            label: 'Currency',
            value: 'INR (₹)',
            iconColor: Color(0xFF059669),
          ),

          Divider(
            height: 1,
            color: colors.outline,
          ),

          const _InformationRow(
            icon: Icons.storage_rounded,
            label: 'Data storage',
            value: 'Local device',
            iconColor: Color(0xFF7C3AED),
          ),
        ],
      ),
    );
  }
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
      ),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 18,
            ),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: colors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: colors.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════
// SIMULATION NOTICE
// ════════════════════════════════════════════

class _SimulationNotice extends StatelessWidget {
  const _SimulationNotice();

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.blue.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.blue.withValues(alpha: 0.13),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.blue.withValues(
                alpha: 0.09,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.info_outline_rounded,
              color: colors.blue,
              size: 19,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'About paper trading',
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'Practice trading with virtual funds and '
                  'simulated market prices. All transactions '
                  'are for demonstration purposes only. '
                  'No real money is involved.',
                  style: TextStyle(
                    color: colors.muted,
                    fontSize: 11,
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════
// BRAND FOOTER
// ════════════════════════════════════════════

class _ProfileFooter extends StatelessWidget {
  const _ProfileFooter();

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Column(
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: colors.blue.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.candlestick_chart_rounded,
            color: colors.blue,
            size: 26,
          ),
        ),

        const SizedBox(height: 10),

        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '021',
                style: TextStyle(
                  color: colors.text,
                ),
              ),
              TextSpan(
                text: 'Trade',
                style: TextStyle(
                  color: colors.blue,
                ),
              ),
            ],
          ),
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          'Paper Trading Platform',
          style: TextStyle(
            color: colors.muted,
            fontSize: 11,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'Trade. Learn. Grow.',
          style: TextStyle(
            color: colors.muted,
            fontSize: 10,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
