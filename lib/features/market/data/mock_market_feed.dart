import 'dart:math';

import '../domain/stock.dart';

class MockMarketFeed {
  MockMarketFeed({Random? random, DateTime Function()? now})
    : _random = random ?? Random(),
      _now = now ?? DateTime.now;

  final Random _random;
  final DateTime Function() _now;
  static const _recentLength = 18;
  static const _chartLimit = 1 + Duration.secondsPerDay ~/ 30;
  static const _bucketMilliseconds = 30 * Duration.millisecondsPerSecond;
  int _nextStock = 0;

  Map<Stock, Quote> initialQuotes() {
    final now = _now();
    return {for (final stock in Stock.values) stock: _openingQuote(stock, now)};
  }

  Quote _openingQuote(Stock stock, DateTime now) {
    final offsets = [
      for (var i = 48; i >= 3; i--) Duration(minutes: 30 * i),
      for (var i = 16; i >= 4; i--) Duration(minutes: 5 * i),
      for (var i = 18; i >= 0; i--) Duration(minutes: i),
    ];
    final close = stock.previousClose;
    final change = stock.openingPrice - close;
    final step = max(1, stock.openingPrice ~/ 1700);
    final last = offsets.length - 1;
    const movement = [0, -2, -3, 0, 2, 1, 3, 0, -1, 2, 4];
    final series = [
      for (var i = 0; i < offsets.length; i++)
        PricePoint(
          now.subtract(offsets[i]),
          close +
              change * i ~/ last +
              (i == last ? 0 : step * movement[i % movement.length]),
        ),
    ];
    return Quote(
      stock: stock,
      price: stock.openingPrice,
      previousPrice: stock.openingPrice,
      history: List.unmodifiable(series),
      recentPrices: List.unmodifiable(
        series.skip(series.length - _recentLength).map((point) => point.price),
      ),
    );
  }

  List<PricePoint> _appendPoint(List<PricePoint> history, int price) {
    final last = history.lastOrNull;
    var now = _now();
    if (last != null && now.isBefore(last.time)) now = last.time;
    int bucket(DateTime time) =>
        time.millisecondsSinceEpoch ~/ _bucketMilliseconds;
    final replaceLast = last != null && bucket(last.time) == bucket(now);
    final kept = replaceLast ? history.take(history.length - 1) : history;
    return List.unmodifiable([
      ...kept.skip(max(0, kept.length - _chartLimit + 1)),
      PricePoint(now, price),
    ]);
  }

  Quote nextQuote(Map<Stock, Quote> quotes) {
    final stock = Stock.values[_nextStock];
    _nextStock = (_nextStock + 1) % Stock.values.length;
    final previous = quotes[stock]!;
    final step = max(1, stock.openingPrice ~/ 1600);
    final movement = _random.nextInt(step) + 1;
    final price = previous.price + (_random.nextBool() ? movement : -movement);
    // Reflect at the bounds so the feed always emits a positive, changed price.
    final boundedPrice =
        price < stock.openingPrice ~/ 2 || price > stock.openingPrice * 2
        ? 2 * previous.price - price
        : price;
    return Quote(
      stock: stock,
      price: boundedPrice,
      previousPrice: previous.price,
      revision: previous.revision + 1,
      history: _appendPoint(previous.history, boundedPrice),
      recentPrices: List.unmodifiable([
        ...previous.recentPrices.skip(
          max(0, previous.recentPrices.length - _recentLength + 1),
        ),
        boundedPrice,
      ]),
    );
  }
}
