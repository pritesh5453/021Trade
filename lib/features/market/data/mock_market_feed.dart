import 'dart:math';

import '../domain/stock.dart';

class MockMarketFeed {
  MockMarketFeed({Random? random}) : _random = random ?? Random();

  final Random _random;
  static const _historyLength = 18;
  int _nextStock = 0;

  Map<Stock, Quote> initialQuotes() => {
    for (final stock in Stock.values)
      stock: Quote(
        stock: stock,
        price: stock.openingPrice,
        previousPrice: stock.openingPrice,
        recentPrices: _openingHistory(stock),
      ),
  };

  List<int> _openingHistory(Stock stock) {
    const steps = [0, -2, 1, -1, 2, 0, 3, 1, 4, 0];
    final close = stock.previousClose;
    final change = stock.openingPrice - close;
    final volatility = max(1, stock.openingPrice ~/ 1600);
    return List.unmodifiable([
      for (var i = 0; i < steps.length; i++)
        close + change * i ~/ (steps.length - 1) + steps[i] * volatility,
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
      recentPrices: List.unmodifiable([
        ...previous.recentPrices.skip(
          max(0, previous.recentPrices.length - _historyLength + 1),
        ),
        boundedPrice,
      ]),
    );
  }
}
