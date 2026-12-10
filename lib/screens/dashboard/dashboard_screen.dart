import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import 'order_activity.dart';
import '../../utils/common_app_bar.dart';
import '../../utils/Shared_UI_widgets.dart';
import '../../utils/stock_details.dart';
import '../../utils/trend_sparkline.dart';
import 'wallet.dart';
import 'market_data.dart';
import 'market_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.onBrowseMarket,
    required this.onFindStocks,
    required this.onOpenProfile,
    required this.onWatchlists,
    required this.onHoldings,
    required this.onOrders,
    super.key,
  });

  final VoidCallback onBrowseMarket;
  final VoidCallback onFindStocks;
  final VoidCallback onOpenProfile;
  final VoidCallback onWatchlists;
  final VoidCallback onHoldings;
  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    final greeting = switch (DateTime.now().hour) {
      >= 5 && < 12 => 'Good morning',
      >= 12 && < 17 => 'Good afternoon',
      _ => 'Good evening',
    };

    final content = ListView(
      key: const PageStorageKey('dashboard'),
      physics: const BouncingScrollPhysics(),
      padding: pageGutter.add(
        const EdgeInsets.only(top: 16, bottom: 28),
      ),
      children: [
        // ─────────────────────────────────────
        // GREETING BANNER
        // ─────────────────────────────────────

        _WelcomeBanner(greeting: greeting),

        const SizedBox(height: 20),

        // ─────────────────────────────────────
        // MARKET INDICES
        // ─────────────────────────────────────

        const _SectionHeader(
          title: 'Market indices',
          subtitle: 'Simulated benchmarks',
        ),

        const SizedBox(height: 10),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final index in MarketBenchmark.values)
              Expanded(
                child: _BenchmarkCard(
                  key: ValueKey(index),
                  index: index,
                ),
              ),
          ],
        ),

        const SizedBox(height: 20),

        // ─────────────────────────────────────
        // QUICK ACTIONS
        // ─────────────────────────────────────

        const _SectionHeader(
          title: 'Quick actions',
        ),

        const SizedBox(height: 10),

        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _Shortcut(
                label: 'Watchlist',
                icon: Icons.bookmark_border_rounded,
                color: const Color(0xFF2563EB),
                onTap: onWatchlists,
              ),
            ),
            Expanded(
              child: _Shortcut(
                label: 'Holdings',
                icon: Icons.donut_large_rounded,
                color: const Color(0xFF7C3AED),
                onTap: onHoldings,
              ),
            ),
            Expanded(
              child: _Shortcut(
                label: 'Orders',
                icon: Icons.receipt_long_rounded,
                color: const Color(0xFF0891B2),
                onTap: onOrders,
              ),
            ),
            Expanded(
              child: _Shortcut(
                label: 'Wallet',
                icon: Icons.account_balance_wallet_outlined,
                color: const Color(0xFF059669),
                onTap: () => showWallet(context),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // ─────────────────────────────────────
        // MARKET OVERVIEW
        // ─────────────────────────────────────

        _SectionHeader(
          title: 'Market overview',
          subtitle: 'Live price and day change',
          trailing: TextButton(
            onPressed: onBrowseMarket,
            style: TextButton.styleFrom(
              foregroundColor: colors.blue,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View all',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 3),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        _MarketOverviewCard(
          onBrowseMarket: onBrowseMarket,
        ),

        const SizedBox(height: 20),
      ],
    );

    return Column(
      children: [
        CommonAppBar(
          onSearch: onFindStocks,
          onActivity: () => showOrderActivity(context),
          onProfile: onOpenProfile,
        ),
        Expanded(child: content),
      ],
    );
  }
}

// ════════════════════════════════════════════
// WELCOME BANNER
// ════════════════════════════════════════════

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({
    required this.greeting,
  });

  final String greeting;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF102A56),
            Color(0xFF1748A6),
            Color(0xFF2563EB),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative background circles
          Positioned(
            right: -55,
            top: -85,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.045),
              ),
            ),
          ),

          Positioned(
            right: -28,
            bottom: -100,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.09),
                  width: 32,
                ),
              ),
            ),
          ),

          // Decorative chart
          const Positioned(
            right: 0,
            bottom: 0,
            child: SizedBox(
              width: 145,
              height: 100,
              child: CustomPaint(
                painter: _BannerChartPainter(),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Live indicator
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LiveDot(
                        color: Color(0xFF4ADE80),
                      ),
                      SizedBox(width: 7),
                      Text(
                        'MARKET LIVE',
                        style: TextStyle(
                          color: Color(0xFFBBF7D0),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  '$greeting,',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 3),

                const Text(
                  'Pritesh',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    height: 1.15,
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
// DECORATIVE BANNER CHART
// ════════════════════════════════════════════

class _BannerChartPainter extends CustomPainter {
  const _BannerChartPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Path()
      ..moveTo(0, size.height * 0.85)
      ..lineTo(size.width * 0.17, size.height * 0.68)
      ..lineTo(size.width * 0.30, size.height * 0.77)
      ..lineTo(size.width * 0.47, size.height * 0.43)
      ..lineTo(size.width * 0.61, size.height * 0.53)
      ..lineTo(size.width * 0.79, size.height * 0.21)
      ..lineTo(size.width, size.height * 0.06);

    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.01),
        ],
      ).createShader(Offset.zero & size);

    canvas.drawPath(fill, fillPaint);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(line, linePaint);
  }

  @override
  bool shouldRepaint(
    covariant _BannerChartPainter oldDelegate,
  ) =>
      false;
}

// ════════════════════════════════════════════
// MARKET BENCHMARK CARD
// ════════════════════════════════════════════

class _BenchmarkCard extends ConsumerWidget {
  const _BenchmarkCard({
    required this.index,
    super.key,
  });

  final MarketBenchmark index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.deskColors;

    final data = ref.watch(
      marketBenchmarkProvider(index),
    );

    final change = data.level - index.previousClose;
    final color = colors.forChange(change);

    final directionIcon = change > 0
        ? Icons.arrow_upward_rounded
        : change < 0
            ? Icons.arrow_downward_rounded
            : Icons.remove_rounded;

    return RepaintBoundary(
      child: Tooltip(
        message: 'Simulated ${index.label} benchmark',
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            13,
            13,
            13,
            10,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: colors.outline,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      index.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      directionIcon,
                      color: color,
                      size: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: NumberText(
                    formatPaise(
                      data.level,
                      currency: false,
                    ),
                    size: 23,
                    weight: FontWeight.w800,
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),

              const SizedBox(height: 4),

              Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: NumberText(
                    '${formatPaise(
                      change,
                      signed: true,
                      currency: false,
                    )} '
                    '(${formatPercent(
                      change,
                      index.previousClose,
                    )})',
                    size: 11,
                    color: color,
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              LayoutBuilder(
                builder: (_, constraints) {
                  return TrendSparkline(
                    values: data.history,
                    color: color,
                    size: Size(
                      constraints.maxWidth,
                      34,
                    ),
                  );
                },
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 6,
                    color: colors.gain,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Live index',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'SIM',
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════
// QUICK ACTION SHORTCUT
// ════════════════════════════════════════════

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colors.outline,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        splashColor: color.withValues(alpha: 0.10),
        highlightColor: color.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 9,
            horizontal: 4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 23,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════
// SECTION HEADER
// ════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.45,
                  ),
                ),
              ),
              if (subtitle case final label?) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(color: colors.muted, fontSize: 12),
                ),
              ],
            ],
          ),
        ),

        ?trailing,
      ],
    );
  }
}

// ════════════════════════════════════════════
// MARKET OVERVIEW CARD
// ════════════════════════════════════════════

class _MarketOverviewCard extends StatelessWidget {
  const _MarketOverviewCard({
    required this.onBrowseMarket,
  });

  final VoidCallback onBrowseMarket;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: colors.outline,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Table header
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
              color: colors.blue.withValues(alpha: 0.035),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'COMPANY',
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),

                  Text(
                    'LTP / CHANGE',
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),

            Divider(
              height: 1,
              thickness: 1,
              color: colors.outline,
            ),

            // Independently updating stock rows
            for (final stock in Stock.values.take(5)) ...[
              if (stock != Stock.values.first)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                  color: colors.outline,
                ),

              RepaintBoundary(
                key: ValueKey(stock),
                child: QuoteRow(
                  stock: stock,
                  showTrend: true,
                  onTap: () => openStockDetail(
                    context,
                    stock,
                  ),
                ),
              ),
            ],

            Divider(
              height: 1,
              thickness: 1,
              color: colors.outline,
            ),

            // Explore all stocks
            InkWell(
              onTap: onBrowseMarket,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.show_chart_rounded,
                      color: colors.blue,
                      size: 18,
                    ),

                    const SizedBox(width: 8),

                    Flexible(
                      child: Text(
                        'Explore all ${Stock.values.length} stocks',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.blue,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(width: 5),

                    Icon(
                      Icons.arrow_forward_rounded,
                      color: colors.blue,
                      size: 16,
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

// ════════════════════════════════════════════
// LIVE STATUS INDICATOR
// ════════════════════════════════════════════

class _LiveDot extends StatelessWidget {
  const _LiveDot({
    required this.color,
  });

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.40),
            blurRadius: 7,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}

