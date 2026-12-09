import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../application/market_overview.dart';
import '../application/market_providers.dart';
import '../domain/stock.dart';
import 'market_snapshot.dart';
import 'quote_row.dart';
import 'stock_detail_screen.dart';

enum _MarketFilter {
  all('All stocks'),
  gainers('Gainers'),
  losers('Losers');

  const _MarketFilter(this.label);

  final String label;
}

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({this.startWithSearch = false, super.key});

  final bool startWithSearch;

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  final _search = TextEditingController();
  var _filter = _MarketFilter.all;
  late var _searchOpen = widget.startWithSearch;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final visibleStocks = _filter == _MarketFilter.all
        ? Stock.values
        : ref.watch(
            stocksByDirectionProvider(_filter == _MarketFilter.gainers),
          );
    final query = _search.text.trim().toLowerCase();
    final stocks = query.isEmpty
        ? visibleStocks
        : visibleStocks
              .where(
                (stock) =>
                    stock.symbol.toLowerCase().contains(query) ||
                    stock.company.toLowerCase().contains(query),
              )
              .toList();

    return CustomScrollView(
      key: const PageStorageKey('market'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: pageGutter,
          sliver: SliverToBoxAdapter(
            child: PageHeading(
              'Market',
              'NSE equities · INR',
              action: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  const _FeedRate(),
                  IconButton.outlined(
                    tooltip: 'Feed settings',
                    visualDensity: VisualDensity.compact,
                    onPressed: _showFeedSettings,
                    icon: const Icon(Icons.tune_rounded, size: 19),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: MarketSnapshot()),
        SliverPadding(
          padding: pageGutter,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 19),
                Row(
                  spacing: 9,
                  children: [
                    Expanded(
                      child: Text(
                        'Live quotes',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Text(
                      '${stocks.length} ${stocks.length == 1 ? 'stock' : 'stocks'}',
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                    IconButton(
                      tooltip: _searchOpen ? 'Close search' : 'Search stocks',
                      onPressed: _toggleSearch,
                      icon: Icon(
                        _searchOpen
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                        color: colors.blue,
                      ),
                    ),
                  ],
                ),
                if (_searchOpen) ...[
                  TextField(
                    controller: _search,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Search stocks',
                      prefixIcon: Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 6),
                ],
                Wrap(
                  spacing: 8,
                  children: [
                    for (final filter in _MarketFilter.values)
                      ChoiceChip(
                        showCheckmark: false,
                        label: Text(filter.label),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                if (stocks.isEmpty)
                  const EmptyPanel(
                    icon: Icons.search_off_rounded,
                    title: 'No matching stocks',
                    message: 'Try a different search or choose another filter.',
                  )
                else
                  const QuoteColumns(),
              ],
            ),
          ),
        ),
        if (stocks.isNotEmpty)
          SliverPadding(
            padding: pageGutter.add(const EdgeInsets.only(bottom: 16)),
            sliver: SliverList.separated(
              itemCount: stocks.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final stock = stocks[index];
                return QuoteRow(
                  key: ValueKey(stock),
                  stock: stock,
                  onTap: () => openStockDetail(context, stock),
                );
              },
            ),
          ),
      ],
    );
  }

  Future<void> _showFeedSettings() {
    final rate = ref.read(tickRateProvider);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(
                  'Feed speed',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
              ),
              for (final option in TickRate.values)
                ListTile(
                  title: Text(option.label),
                  subtitle: Text(option.description),
                  trailing: rate == option
                      ? Icon(
                          Icons.check_circle,
                          color: sheetContext.deskColors.gain,
                        )
                      : const Icon(Icons.radio_button_unchecked),
                  onTap: () {
                    ref.read(tickRateProvider.notifier).setRate(option);
                    Navigator.pop(sheetContext);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedRate extends ConsumerWidget {
  const _FeedRate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref.watch(tickRateProvider);
    final colors = context.deskColors;
    return Tooltip(
      message: rate.description,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.selected,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Row(
            spacing: 5,
            children: [
              Icon(Icons.circle, size: 6, color: colors.gain),
              Text(
                rate.status,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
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
