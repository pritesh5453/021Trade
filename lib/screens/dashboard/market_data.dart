import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';

enum Stock {
  reliance('RELIANCE', 'Reliance Industries', 'RE', 136450, 135125),
  tcs('TCS', 'Tata Consultancy Services', 'TC', 382840, 380500),
  infy('INFY', 'Infosys', 'IN', 154665, 155800),
  hdfcBank('HDFCBANK', 'HDFC Bank', 'HD', 169420, 168240),
  iciciBank('ICICIBANK', 'ICICI Bank', 'IC', 128575, 127680),
  sbin('SBIN', 'State Bank of India', 'SB', 82130, 82510),
  itc('ITC', 'ITC Limited', 'IT', 42185, 41920),
  lt('LT', 'Larsen & Toubro', 'LT', 356010, 353450),
  bhartiAirtel('BHARTIARTL', 'Bharti Airtel', 'BA', 173260, 174125),
  axisBank('AXISBANK', 'Axis Bank', 'AX', 114595, 113780);

  const Stock(
    this.symbol,
    this.company,
    this.initials,
    this.openingPrice,
    this.previousClose,
  );

  final String symbol;
  final String company;
  final String initials;
  final int openingPrice;
  final int previousClose;

  bool matchesQuery(String normalizedQuery) =>
      symbol.toLowerCase().contains(normalizedQuery) ||
      company.toLowerCase().contains(normalizedQuery);

  static Stock fromSymbol(String symbol) =>
      values.firstWhere((stock) => stock.symbol == symbol);
}

class PricePoint {
  const PricePoint(this.time, this.price);

  final DateTime time;
  final int price;
}

class Quote {
  const Quote({
    required this.stock,
    required this.price,
    required this.previousPrice,
    this.revision = 0,
    this.recentPrices = const [],
    this.history = const [],
  });

  final Stock stock;
  final int price;
  final int previousPrice;
  final int revision;
  final List<int> recentPrices;
  final List<PricePoint> history;

  int get change => price - stock.previousClose;
  bool get movedUp => price > previousPrice;
}

// Snapshots in the same bucket share their completed points.
class _ChartHistory extends ListBase<PricePoint> {
  _ChartHistory(this.completed, this.latest);

  final List<PricePoint> completed;
  final PricePoint latest;

  @override
  int get length => completed.length + 1;

  @override
  set length(int value) => throw UnsupportedError('Chart history is immutable');

  @override
  PricePoint operator [](int index) {
    RangeError.checkValidIndex(index, this);
    return index == completed.length ? latest : completed[index];
  }

  @override
  void operator []=(int index, PricePoint value) =>
      throw UnsupportedError('Chart history is immutable');
}

// Simulated quote feed

class MockMarketFeed {
  MockMarketFeed({math.Random? random, DateTime Function()? now})
    : _random = random ?? math.Random(),
      _now = now ?? DateTime.now;

  final math.Random _random;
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
    final step = math.max(1, stock.openingPrice ~/ 1700);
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

  List<PricePoint> _appendPoint(
    List<PricePoint> history,
    int price,
    DateTime now,
  ) {
    final last = history.lastOrNull;
    if (last != null && now.isBefore(last.time)) now = last.time;
    int bucket(DateTime time) =>
        time.millisecondsSinceEpoch ~/ _bucketMilliseconds;
    final replaceLast = last != null && bucket(last.time) == bucket(now);
    final point = PricePoint(now, price);
    if (replaceLast && history is _ChartHistory) {
      return _ChartHistory(history.completed, point);
    }
    final count = replaceLast ? history.length - 1 : history.length;
    final start = math.max(0, count - _chartLimit + 1);
    final completed = List<PricePoint>.unmodifiable(
      history.getRange(start, count),
    );
    return _ChartHistory(completed, point);
  }

  Quote nextQuote(Map<Stock, Quote> quotes) {
    final stock = Stock.values[_nextStock];
    _nextStock = (_nextStock + 1) % Stock.values.length;
    return _moveQuote(quotes[stock]!, _now());
  }

  Map<Stock, Quote> nextQuotes(Map<Stock, Quote> quotes) {
    final now = _now();
    return {
      for (final stock in Stock.values) stock: _moveQuote(quotes[stock]!, now),
    };
  }

  Quote _moveQuote(Quote previous, DateTime now) {
    final stock = previous.stock;
    final step = math.max(1, stock.openingPrice ~/ 1600);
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
      history: _appendPoint(previous.history, boundedPrice, now),
      recentPrices: List.unmodifiable([
        ...previous.recentPrices.skip(
          math.max(0, previous.recentPrices.length - _recentLength + 1),
        ),
        boundedPrice,
      ]),
    );
  }
}

// Live quote providers

enum TickRate {
  normal('Normal', Duration(milliseconds: 1500)),
  fast('Stress', Duration(milliseconds: 200)),
  extreme('High stress', Duration(milliseconds: 10));

  const TickRate(this.label, this.interval);

  final String label;
  final Duration interval;

  bool get _updatesAllStocks => this != extreme;

  int get _ticksPerSecond =>
      Duration.microsecondsPerSecond ~/ interval.inMicroseconds;

  double get _intervalSeconds =>
      interval.inMilliseconds / Duration.millisecondsPerSecond;

  String get status => _updatesAllStocks
      ? 'All stocks / ${_intervalSeconds}s'
      : '$_ticksPerSecond ticks/s';

  String get description => _updatesAllStocks
      ? 'All stocks update every $_intervalSeconds seconds'
      : '${_ticksPerSecond ~/ Stock.values.length}/sec per stock · '
            '$_ticksPerSecond/sec total';
}

final tickRateProvider = NotifierProvider<TickRateController, TickRate>(
  TickRateController.new,
);

class TickRateController extends Notifier<TickRate> {
  @override
  TickRate build() => TickRate.fast;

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
      _timer = Timer.periodic(rate.interval, (_) {
        if (rate._updatesAllStocks) {
          state = Map.unmodifiable(feed.nextQuotes(state));
          return;
        }
        // High stress staggers single-symbol updates.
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

// Market breadth and movers

typedef MarketOverview = ({
  int advancing,
  int declining,
  Stock? topGainer,
  Stock? topLoser,
});

final marketOverviewProvider = Provider.autoDispose<MarketOverview>((ref) {
  return ref.watch(
    marketProvider.select((quotes) {
      var advancing = 0;
      var declining = 0;
      Quote? topGainer;
      Quote? topLoser;
      for (final quote in quotes.values) {
        if (quote.change > 0) {
          advancing++;
          if (topGainer == null || _compareDayChange(quote, topGainer) > 0) {
            topGainer = quote;
          }
        } else if (quote.change < 0) {
          declining++;
          if (topLoser == null || _compareDayChange(quote, topLoser) < 0) {
            topLoser = quote;
          }
        }
      }
      return (
        advancing: advancing,
        declining: declining,
        topGainer: topGainer?.stock,
        topLoser: topLoser?.stock,
      );
    }),
  );
});

final stocksByDirectionProvider = Provider.autoDispose
    .family<List<Stock>, bool>(
      (ref, positive) => [
        for (final stock in Stock.values)
          if (ref.watch(
            quoteProvider(
              stock,
            ).select((quote) => positive ? quote.change > 0 : quote.change < 0),
          ))
            stock,
      ],
    );

int _compareDayChange(Quote a, Quote b) => (a.change * b.stock.previousClose)
    .compareTo(b.change * a.stock.previousClose);

// Benchmark values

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
