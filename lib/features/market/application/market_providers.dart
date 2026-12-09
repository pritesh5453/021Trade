import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_market_feed.dart';
import '../domain/stock.dart';

enum TickRate {
  normal('Normal', Duration(seconds: 2)),
  fast('Stress', Duration(milliseconds: 20)),
  extreme('High stress', Duration(milliseconds: 10));

  const TickRate(this.label, this.interval);

  final String label;
  final Duration interval;

  int get _ticksPerSecond =>
      Duration.microsecondsPerSecond ~/ interval.inMicroseconds;

  String get status => this == normal
      ? '1 tick / ${interval.inSeconds}s'
      : '$_ticksPerSecond ticks/s';

  String get description => this == normal
      ? 'One stock every ${interval.inSeconds} seconds'
      : '${_ticksPerSecond ~/ Stock.values.length}/sec per stock · '
            '$_ticksPerSecond/sec total';
}

final tickRateProvider = NotifierProvider<TickRateController, TickRate>(
  TickRateController.new,
);

class TickRateController extends Notifier<TickRate> {
  @override
  TickRate build() => TickRate.normal;

  void setRate(TickRate rate) => state = rate;
}

final mockMarketFeedProvider = Provider<MockMarketFeed>(
  (ref) => MockMarketFeed(),
);

final marketProvider = NotifierProvider<MarketController, Map<Stock, Quote>>(
  MarketController.new,
);

final quoteProvider = Provider.autoDispose.family<Quote, Stock>((ref, stock) {
  return ref.watch(marketProvider.select((quotes) => quotes[stock]!));
});

class MarketController extends Notifier<Map<Stock, Quote>> {
  Timer? _timer;

  @override
  Map<Stock, Quote> build() {
    final feed = ref.watch(mockMarketFeedProvider);
    void start(TickRate rate) {
      _timer?.cancel();
      // Each timer callback touches one symbol, with ticks staggered evenly.
      _timer = Timer.periodic(rate.interval, (_) {
        final quote = feed.nextQuote(state);
        state = Map.unmodifiable({...state, quote.stock: quote});
      });
    }

    start(ref.read(tickRateProvider));
    ref.listen(tickRateProvider, (_, rate) => start(rate));
    ref.onDispose(() => _timer?.cancel());
    return Map.unmodifiable(feed.initialQuotes());
  }
}
