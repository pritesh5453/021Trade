import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../market/domain/stock.dart';
import '../../trading/application/trading_controller.dart';
import '../../trading/presentation/trade_ticket.dart';
import '../application/holdings_providers.dart';

class HoldingsScreen extends ConsumerStatefulWidget {
  const HoldingsScreen({required this.onBrowseMarket, super.key});

  final VoidCallback onBrowseMarket;

  @override
  ConsumerState<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends ConsumerState<HoldingsScreen> {
  var _sort = HoldingsSort.profit;

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(tradingProvider);
    final hasPositions = account.value?.positions.isNotEmpty ?? false;
    return CustomScrollView(
      key: const PageStorageKey('holdings'),
      slivers: [
        SliverPadding(
          padding: pageGutter,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeading('Holdings', 'Live portfolio valuation'),
                if (account.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (account.hasError)
                  LoadError(
                    message: 'Your portfolio could not be restored.',
                    retry: () => ref.invalidate(tradingProvider),
                  )
                else ...[
                  const _PortfolioSummary(),
                  const SizedBox(height: 20),
                  if (!hasPositions)
                    EmptyPanel(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'No holdings yet',
                      message: 'Buy shares to start tracking your portfolio.',
                      action: FilledButton(
                        onPressed: widget.onBrowseMarket,
                        child: const Text('Browse market'),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Positions',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        PopupMenuButton<HoldingsSort>(
                          initialValue: _sort,
                          tooltip: 'Sort holdings',
                          onSelected: (sort) => setState(() => _sort = sort),
                          itemBuilder: (_) => [
                            for (final sort in HoldingsSort.values)
                              CheckedPopupMenuItem(
                                value: sort,
                                checked: _sort == sort,
                                child: Text(
                                  sort == HoldingsSort.symbol
                                      ? 'Symbol (A–Z)'
                                      : '${sort.label} (high to low)',
                                ),
                              ),
                          ],
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.sort_rounded, size: 19),
                                const SizedBox(width: 6),
                                Text(_sort.label),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const _HoldingColumns(),
                  ],
                ],
              ],
            ),
          ),
        ),
        if (hasPositions)
          SliverPadding(
            padding: pageGutter.add(const EdgeInsets.only(bottom: 16)),
            sliver: _HoldingsSliver(sort: _sort),
          ),
      ],
    );
  }
}

class _PortfolioSummary extends ConsumerWidget {
  const _PortfolioSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(portfolioTotalsProvider);
    final profit = totals.value - totals.invested;
    final color = context.deskColors.forChange(profit);
    return DeskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('TOTAL P&L', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: NumberText(
                  formatPaise(profit, signed: true),
                  size: 28,
                  color: color,
                  alignment: Alignment.centerLeft,
                ),
              ),
              const SizedBox(width: 10),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  child: Text(
                    formatPercent(profit, totals.invested),
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(child: _SummaryAmount('Invested', totals.invested)),
              const SizedBox(width: 12),
              Expanded(child: _SummaryAmount('Current value', totals.value)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryAmount extends StatelessWidget {
  const _SummaryAmount(this.label, this.paise);

  final String label;
  final int paise;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(color: context.deskColors.muted, fontSize: 12),
      ),
      const SizedBox(height: 4),
      NumberText(formatPaise(paise), alignment: Alignment.centerLeft),
    ],
  );
}

class _HoldingColumns extends StatelessWidget {
  const _HoldingColumns();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        spacing: 8,
        children: [
          Expanded(flex: 11, child: Text('STOCK / QTY', style: style)),
          Expanded(
            flex: 8,
            child: Text('LTP / AVG', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 10,
            child: Text(
              'VALUE / P&L',
              style: style,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _HoldingsSliver extends ConsumerWidget {
  const _HoldingsSliver({required this.sort});

  final HoldingsSort sort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stocks = ref.watch(holdingOrderProvider(sort)).stocks;
    return SliverList.builder(
      itemCount: stocks.length,
      findChildIndexCallback: (key) {
        final index = stocks.indexOf((key as ValueKey<Stock>).value);
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) {
        final stock = stocks[index];
        return _HoldingRow(key: ValueKey(stock), stock: stock);
      },
    );
  }
}

class _HoldingRow extends ConsumerWidget {
  const _HoldingRow({required this.stock, super.key});

  final Stock stock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holding = ref.watch(holdingValueProvider(stock));
    if (holding == null) return const SizedBox.shrink();
    final position = holding.position;
    final colors = context.deskColors;
    final color = colors.forChange(holding.profit);
    return Column(
      children: [
        Material(
          color: colors.surface,
          child: InkWell(
            onTap: () => openTradeTicket(context, stock),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    flex: 11,
                    child: Row(
                      children: [
                        StockMark(stock, size: 30),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  stock.symbol,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                '${position.quantity} shares',
                                style: TextStyle(
                                  color: colors.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 3,
                      children: [
                        NumberText(formatPaise(holding.quote)),
                        NumberText(
                          formatPaise(position.averagePrice),
                          size: 11,
                          color: colors.muted,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 3,
                      children: [
                        NumberText(formatPaise(holding.value)),
                        NumberText(
                          '${formatPaise(holding.profit, signed: true)} '
                          '(${formatPercent(holding.profit, position.cost)})',
                          size: 11,
                          color: color,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(),
      ],
    );
  }
}
