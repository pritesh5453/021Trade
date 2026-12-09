import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../../core/trend_sparkline.dart';
import '../../market/domain/stock.dart';
import '../../trading/application/trading_controller.dart';
import '../../trading/presentation/trade_ticket.dart';
import '../application/holdings_providers.dart';
import '../application/portfolio_trend.dart';

enum _PortfolioView { holdings, positions }

class HoldingsScreen extends ConsumerStatefulWidget {
  const HoldingsScreen({required this.onBrowseMarket, super.key});

  final VoidCallback onBrowseMarket;

  @override
  ConsumerState<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends ConsumerState<HoldingsScreen> {
  final _search = TextEditingController();
  var _sort = HoldingsSort.profit;
  var _view = _PortfolioView.holdings;
  var _showSearch = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(tradingProvider);
    final hasPositions = account.value?.positions.isNotEmpty ?? false;
    return CustomScrollView(
      key: const PageStorageKey('holdings'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: pageGutter.add(const EdgeInsets.only(top: 16)),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Holdings',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.headlineLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: 'About holdings',
                            icon: const Icon(
                              Icons.info_outline_rounded,
                              size: 19,
                            ),
                            onPressed: _showHoldingInfo,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: _showSearch
                          ? 'Close portfolio search'
                          : 'Search holdings',
                      icon: Icon(
                        _showSearch
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                      ),
                      onPressed: () => setState(() {
                        _showSearch = !_showSearch;
                        if (!_showSearch) _search.clear();
                      }),
                    ),
                  ],
                ),
                if (_showSearch) ...[
                  const SizedBox(height: 5),
                  TextField(
                    controller: _search,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Search holdings',
                      prefixIcon: Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SizedBox(height: 8),
                SegmentedButton<_PortfolioView>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: _PortfolioView.holdings,
                      label: Text('Holdings'),
                    ),
                    ButtonSegment(
                      value: _PortfolioView.positions,
                      label: Text('Positions'),
                    ),
                  ],
                  selected: {_view},
                  onSelectionChanged: (value) =>
                      setState(() => _view = value.single),
                ),
                const SizedBox(height: 12),
                if (account.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (account.hasError)
                  LoadError(
                    message: 'Your portfolio could not be restored.',
                    retry: () => ref.invalidate(tradingProvider),
                  )
                else ...[
                  const _PortfolioSummary(),
                  const SizedBox(height: 12),
                  if (!hasPositions)
                    EmptyPanel(
                      icon: Icons.work_outline_rounded,
                      title: _view == _PortfolioView.holdings
                          ? 'No holdings yet'
                          : 'No open positions',
                      message: 'Buy shares to start tracking your portfolio.',
                      action: FilledButton(
                        onPressed: widget.onBrowseMarket,
                        child: const Text('Browse market'),
                      ),
                    )
                  else
                    Align(alignment: Alignment.centerRight, child: _sortMenu()),
                ],
              ],
            ),
          ),
        ),
        if (hasPositions)
          SliverPadding(
            padding: pageGutter.add(const EdgeInsets.only(top: 10, bottom: 16)),
            sliver: _HoldingsSliver(
              sort: _sort,
              positionsView: _view == _PortfolioView.positions,
              query: _search.text.trim().toLowerCase(),
            ),
          ),
      ],
    );
  }

  Widget _sortMenu() => PopupMenuButton<HoldingsSort>(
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
    child: DeskCard(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          const Icon(Icons.sort_rounded, size: 17),
          Text('Sort: ${_sort.label}'),
          const Icon(Icons.expand_more_rounded, size: 17),
        ],
      ),
    ),
  );

  void _showHoldingInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Portfolio value'),
        content: const Text(
          'Holdings shows live profit and loss. Positions breaks down the cost and current value of each open holding.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _PortfolioSummary extends ConsumerWidget {
  const _PortfolioSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(portfolioTotalsProvider);
    final trend = ref.watch(portfolioTrendProvider);
    final profit = totals.value - totals.invested;
    final color = context.deskColors.forChange(profit);
    return DeskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 10,
            children: [
              Expanded(child: _SummaryAmount('Invested', totals.invested)),
              Expanded(
                child: _SummaryAmount(
                  'Current value',
                  totals.value,
                  right: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Text(
                      'TOTAL P&L',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    NumberText(
                      '${formatPaise(profit, signed: true)} '
                      '(${formatPercent(profit, totals.invested)})',
                      size: 18,
                      color: color,
                      alignment: Alignment.centerLeft,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              TrendSparkline(
                values: trend,
                color: color,
                size: const Size(67, 31),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryAmount extends StatelessWidget {
  const _SummaryAmount(this.label, this.paise, {this.right = false});

  final String label;
  final int paise;
  final bool right;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: right
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    spacing: 4,
    children: [
      Text(
        label,
        style: TextStyle(color: context.deskColors.muted, fontSize: 12),
      ),
      NumberText(
        formatPaise(paise),
        alignment: right ? Alignment.centerRight : Alignment.centerLeft,
      ),
    ],
  );
}

class _HoldingsSliver extends ConsumerWidget {
  const _HoldingsSliver({
    required this.sort,
    required this.positionsView,
    required this.query,
  });

  final HoldingsSort sort;
  final bool positionsView;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stocks = ref
        .watch(holdingOrderProvider(sort))
        .stocks
        .where(
          (stock) =>
              stock.symbol.toLowerCase().contains(query) ||
              stock.company.toLowerCase().contains(query),
        )
        .toList();
    if (stocks.isEmpty) {
      return const SliverToBoxAdapter(
        child: EmptyPanel(
          icon: Icons.search_off_rounded,
          title: 'No matching holdings',
          message: 'Try another company name or stock symbol.',
        ),
      );
    }
    final colors = context.deskColors;
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      sliver: SliverPadding(
        padding: const EdgeInsets.all(1),
        sliver: SliverList.builder(
          itemCount: stocks.length,
          findChildIndexCallback: (key) {
            final index = stocks.indexOf((key as ValueKey<Stock>).value);
            return index < 0 ? null : index;
          },
          itemBuilder: (context, index) {
            final stock = stocks[index];
            return _HoldingRow(
              key: ValueKey(stock),
              stock: stock,
              positionsView: positionsView,
              first: index == 0,
              last: index == stocks.length - 1,
            );
          },
        ),
      ),
    );
  }
}

class _HoldingRow extends ConsumerWidget {
  const _HoldingRow({
    required this.stock,
    required this.positionsView,
    required this.first,
    required this.last,
    super.key,
  });

  final Stock stock;
  final bool positionsView;
  final bool first;
  final bool last;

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
          borderRadius: BorderRadius.vertical(
            top: first ? const Radius.circular(15) : Radius.zero,
            bottom: last ? const Radius.circular(15) : Radius.zero,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openTradeTicket(context, stock),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              child: Row(
                spacing: 7,
                children: [
                  StockMark(stock, size: 30),
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stock.symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Wrap(
                          spacing: 6,
                          children: [
                            Text(
                              '${position.quantity} shares',
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              'Avg ${formatPaise(position.averagePrice)}',
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        if (!positionsView)
                          Text(
                            'Value ${formatPaise(holding.value)}',
                            style: TextStyle(color: colors.muted, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 2,
                      children: [
                        NumberText(
                          formatPaise(
                            positionsView ? holding.value : holding.quote,
                          ),
                        ),
                        if (positionsView)
                          NumberText(
                            'Cost ${formatPaise(position.cost)}',
                            size: 11,
                            color: colors.muted,
                          )
                        else ...[
                          NumberText(
                            formatPaise(holding.profit, signed: true),
                            size: 12,
                            color: color,
                          ),
                          NumberText(
                            ' (${formatPercent(holding.profit, position.cost)})',
                            size: 11,
                            color: color,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!last) const Divider(),
      ],
    );
  }
}
