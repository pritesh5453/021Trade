import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money.dart';
import '../../market/application/market_providers.dart';
import '../../market/domain/stock.dart';

/// Illustrative benchmarks derived from the app's simulated stock universe.
enum MarketBenchmark {
  nifty('NIFTY 50', 2465965, Stock.values),
  sensex('SENSEX', 8127769, [
    Stock.reliance,
    Stock.tcs,
    Stock.hdfcBank,
    Stock.iciciBank,
    Stock.lt,
    Stock.bhartiAirtel,
  ]);

  const MarketBenchmark(this.label, this.previousClose, this.basket);

  final String label;
  final int previousClose;
  final List<Stock> basket;
}

typedef BenchmarkValue = ({int level, List<int> history});

final marketBenchmarkProvider = Provider.autoDispose
    .family<BenchmarkValue, MarketBenchmark>((ref, index) {
      final quotes = [
        for (final stock in index.basket) ref.watch(quoteProvider(stock)),
      ];
      const scale = 1000000;
      int indexLevel(int Function(Quote) priceOf) {
        var relativeChange = 0;
        for (final quote in quotes) {
          final close = quote.stock.previousClose;
          relativeChange += roundRatio((priceOf(quote) - close) * scale, close);
        }
        return index.previousClose +
            roundRatio(
              index.previousClose * relativeChange,
              quotes.length * scale,
            );
      }

      const points = 12;
      return (
        level: indexLevel((quote) => quote.price),
        history: List.unmodifiable([
          for (var i = 0; i < points; i++)
            indexLevel((quote) {
              final recent = quote.recentPrices;
              return recent.isEmpty
                  ? quote.price
                  : recent[math.max(0, recent.length - points + i)];
            }),
        ]),
      );
    });
