import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../market/application/market_providers.dart';
import '../../market/domain/stock.dart';
import '../../trading/application/trading_controller.dart';
import '../../trading/domain/trading_account.dart';

enum HoldingsSort {
  profit('P&L'),
  symbol('Symbol'),
  value('Current value');

  const HoldingsSort(this.label);

  final String label;
}

typedef HoldingValue = ({Position position, int quote});

extension HoldingMetrics on HoldingValue {
  int get value => position.quantity * quote;
  int get profit => value - position.cost;
}

typedef PortfolioTotals = ({int invested, int value});

final holdingValueProvider = Provider.autoDispose.family<HoldingValue?, Stock>((
  ref,
  stock,
) {
  final position = ref.watch(
    tradingProvider.select((account) => account.value?.positions[stock]),
  );
  if (position == null) return null;
  final quote = ref.watch(quoteProvider(stock).select((quote) => quote.price));
  return (position: position, quote: quote);
});

// A single projection supplies both totals and sorting from the same snapshot.
final _portfolioProvider = Provider.autoDispose<Map<Stock, HoldingValue>>((
  ref,
) {
  final positions = ref.watch(
    tradingProvider.select((account) => account.value?.positions),
  );
  return {
    for (final stock in positions?.keys ?? const <Stock>[])
      stock: ?ref.watch(holdingValueProvider(stock)),
  };
});

final portfolioTotalsProvider = Provider.autoDispose<PortfolioTotals>((ref) {
  var invested = 0;
  var value = 0;
  for (final holding in ref.watch(_portfolioProvider).values) {
    invested += holding.position.cost;
    value += holding.value;
  }
  return (invested: invested, value: value);
});

final holdingOrderProvider = Provider.autoDispose
    .family<HoldingOrder, HoldingsSort>((ref, sort) {
      final holdings = ref.watch(_portfolioProvider);
      final stocks = holdings.keys.toList()
        ..sort((a, b) {
          final byMetric = switch (sort) {
            HoldingsSort.profit => holdings[b]!.profit.compareTo(
              holdings[a]!.profit,
            ),
            HoldingsSort.value => holdings[b]!.value.compareTo(
              holdings[a]!.value,
            ),
            HoldingsSort.symbol => 0,
          };
          return byMetric == 0 ? a.symbol.compareTo(b.symbol) : byMetric;
        });
      return HoldingOrder(stocks);
    });

@immutable
class HoldingOrder {
  HoldingOrder(List<Stock> stocks) : stocks = List.unmodifiable(stocks);

  final List<Stock> stocks;

  @override
  bool operator ==(Object other) =>
      other is HoldingOrder && listEquals(stocks, other.stocks);

  @override
  int get hashCode => Object.hashAll(stocks);
}
