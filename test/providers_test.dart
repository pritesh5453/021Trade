import 'dart:async';
import 'dart:math';

import 'package:assignment/core/app_preference.dart';
import 'package:assignment/screens/dashboard/market_data.dart';
import 'package:assignment/screens/holdings/holdings_providers.dart';
import 'package:assignment/screens/orders/trading_account.dart';
import 'package:assignment/screens/watchlist/watchlists_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';

void main() {
  test(
    'chart history keeps the current price and coalesces ticks in each bucket',
    () {
      var now = DateTime.utc(2026, 12, 9, 10);
      final feed = MockMarketFeed(random: Random(5), now: () => now);
      final quotes = feed.initialQuotes();
      final opening = quotes[Stock.reliance]!;
      expect(opening.history.first.time, now.subtract(const Duration(days: 1)));
      expect(opening.history.last.price, opening.price);

      now = now.add(const Duration(seconds: 2));
      final changed = feed.nextQuote(quotes);
      expect(changed.stock, Stock.reliance);
      expect(changed.history, hasLength(opening.history.length));
      expect(changed.history.last.time, now);
      expect(changed.history.last.price, changed.price);
      expect(changed.recentPrices.last, changed.price);

      now = now.add(const Duration(milliseconds: 200));
      final sameBucket = feed.nextQuotes({
        ...quotes,
        Stock.reliance: changed,
      })[Stock.reliance]!;
      expect(sameBucket.history, hasLength(changed.history.length));
      expect(sameBucket.history.last.price, sameBucket.price);
      expect(changed.history.last.price, changed.price);
      expect(
        () => sameBucket.history[0] = sameBucket.history.last,
        throwsUnsupportedError,
      );

      now = DateTime.utc(2026, 12, 9, 10, 0, 30);
      final nextBucket = feed.nextQuotes({
        ...quotes,
        Stock.reliance: sameBucket,
      })[Stock.reliance]!;
      expect(nextBucket.history, hasLength(sameBucket.history.length + 1));
      expect(
        nextBucket.history[nextBucket.history.length - 2],
        sameBucket.history.last,
      );
      expect(nextBucket.history.last.time, now);
    },
  );

  test('full chart history rolls forward without growing', () {
    final now = DateTime.utc(2026, 12, 9, 10);
    final feed = MockMarketFeed(random: Random(5), now: () => now);
    const stock = Stock.reliance;
    const limit = 1 + Duration.secondsPerDay ~/ 30;
    final history = [
      for (var index = limit; index > 0; index--)
        PricePoint(
          now.subtract(Duration(seconds: index * 30)),
          stock.openingPrice,
        ),
    ];
    final quote = feed.nextQuote({
      stock: Quote(
        stock: stock,
        price: stock.openingPrice,
        previousPrice: stock.openingPrice,
        history: history,
      ),
    });
    expect(quote.history, hasLength(limit));
    expect(quote.history.first, same(history[1]));
    expect(quote.history.last.price, quote.price);
  });

  test('watchlists restore saved order, rename, and deletions', () async {
    final store = MemoryStore();
    final first = _container(store);
    addTearDown(first.dispose);
    final starterLists = await first.read(watchlistsProvider.future);
    final controller = first.read(watchlistsProvider.notifier);
    final id = await controller.create('Banks');
    await controller.addStocks(id, [
      Stock.sbin,
      Stock.axisBank,
      Stock.hdfcBank,
    ]);
    await controller.addStocks(id, [Stock.axisBank]);
    await controller.reorder(id, 2, 0);
    await controller.removeStock(id, Stock.sbin);
    await controller.rename(id, 'Core banks');
    for (final list in starterLists) {
      await controller.delete(list.id);
    }

    final restarted = _container(store);
    addTearDown(restarted.dispose);
    final lists = await restarted.read(watchlistsProvider.future);
    expect(lists.single.name, 'Core banks');
    expect(lists.single.stocks, [Stock.hdfcBank, Stock.axisBank]);
    await restarted.read(watchlistsProvider.notifier).delete(id);

    final empty = _container(store);
    addTearDown(empty.dispose);
    expect(await empty.read(watchlistsProvider.future), isEmpty);
  });

  test('order commit is serialized and a failed save can be retried', () async {
    final store = MemoryStore()..writeGate = Completer<void>();
    final container = _container(store);
    addTearDown(container.dispose);
    final initial = await container.read(tradingProvider.future);
    final controller = container.read(tradingProvider.notifier);
    final ltp = container.read(marketProvider)[Stock.tcs]!.price;
    Future<TradeOrder> buy() =>
        controller.submit(stock: Stock.tcs, side: OrderSide.buy, quantity: 2);
    final first = buy();
    await expectLater(buy(), throwsA(isA<TradeFailure>()));
    expect(container.read(tradingProvider).requireValue.cash, initial.cash);
    store.writeGate!.complete();
    final fill = await first;
    expect(fill.price, ltp);
    expect(fill.value, 2 * ltp);

    store.failWrites = true;
    await expectLater(buy(), throwsA(isA<TradeFailure>()));
    expect(container.read(tradingProvider).requireValue.orders.length, 1);
    store.failWrites = false;
    await buy();

    final restarted = _container(store);
    addTearDown(restarted.dispose);
    final restored = await restarted.read(tradingProvider.future);
    expect(restored.orders.map((order) => order.id), [2, 1]);
    expect(
      restored.cash,
      initial.cash -
          restored.orders.fold<int>(0, (sum, order) => sum + order.value),
    );
    expect(restored.positions[Stock.tcs]!.quantity, 4);
  });

  testWidgets('100 ticks per second notify only their own quote listeners', (
    tester,
  ) async {
    final container = _container(MemoryStore());
    try {
      final hits = {for (final stock in Stock.values) stock: 0};
      for (final stock in Stock.values) {
        container.listen(quoteProvider(stock), (previous, next) {
          expectSync(next.stock, stock);
          expectSync(next.previousPrice, previous!.price);
          expectSync(next.price, isNot(previous.price));
          hits[stock] = hits[stock]! + 1;
        });
      }
      container.read(tickRateProvider.notifier).setRate(TickRate.extreme);
      // Advancing in tick-sized steps also flushes Riverpod between ticks.
      for (var tick = 0; tick < 100; tick++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(hits.values, everyElement(10));
    } finally {
      container.dispose();
    }
  });

  testWidgets('default stress mode updates all stocks together every 200 ms', (
    tester,
  ) async {
    final container = _container(MemoryStore());
    try {
      expect(container.read(tickRateProvider), TickRate.fast);
      var updates = 0;
      container.listen(marketProvider, (_, _) => updates++);
      var previous = container.read(marketProvider);
      await tester.pump(const Duration(milliseconds: 199));
      expect(updates, 0);

      for (var tick = 1; tick <= 5; tick++) {
        await tester.pump(Duration(milliseconds: tick == 1 ? 1 : 200));
        expect(updates, tick);
        final current = container.read(marketProvider);
        for (final stock in Stock.values) {
          final quote = container.read(quoteProvider(stock));
          expect(quote, same(current[stock]));
          expect(quote.revision, tick);
          expect(quote.previousPrice, previous[stock]!.price);
          expect(quote.price, isNot(quote.previousPrice));
        }
        previous = current;
      }
    } finally {
      container.dispose();
    }
  });

  testWidgets('normal mode updates every stock together every 1.5 seconds', (
    tester,
  ) async {
    final container = _container(MemoryStore());
    try {
      container.read(tickRateProvider.notifier).setRate(TickRate.normal);
      var updates = 0;
      container.listen(marketProvider, (_, _) => updates++);
      final initial = container.read(marketProvider);
      await tester.pump(const Duration(milliseconds: 1499));
      expect(container.read(marketProvider), same(initial));
      expect(updates, 0);

      await tester.pump(const Duration(milliseconds: 1));
      final firstTick = container.read(marketProvider);
      expect(updates, 1);
      expect(
        firstTick.values.map((quote) => quote.history.last.time).toSet(),
        hasLength(1),
      );

      await tester.pump(const Duration(milliseconds: 1500));
      final secondTick = container.read(marketProvider);
      expect(updates, 2);
      for (final stock in Stock.values) {
        final first = firstTick[stock]!;
        final second = secondTick[stock]!;
        expect(first.revision, 1);
        expect(first.price, isNot(initial[stock]!.price));
        expect(second.revision, 2);
        expect(second.previousPrice, first.price);
        expect(second.price, isNot(first.price));
        expect(container.read(quoteProvider(stock)), same(second));
      }
    } finally {
      container.dispose();
    }
  });

  testWidgets('P&L order crosses while totals match independent rows', (
    tester,
  ) async {
    final store = MemoryStore();
    final container = _container(store, feed: _CrossingFeed());
    try {
      await store.write(
        TradingController.storageKey,
        TradingAccount(
          cash: 0,
          positions: {
            Stock.reliance: Position(
              quantity: 1,
              cost: Stock.reliance.openingPrice,
            ),
            Stock.tcs: Position(quantity: 1, cost: Stock.tcs.openingPrice - 10),
          },
          orders: [],
        ).toJson(),
      );
      await container.read(tradingProvider.future);
      final order = container.listen(
        holdingOrderProvider(HoldingsSort.profit),
        (_, _) {},
      );
      final totals = container.listen(portfolioTotalsProvider, (_, _) {});
      expect(order.read().stocks, [Stock.tcs, Stock.reliance]);

      await tester.pump(TickRate.fast.interval);
      expect(order.read().stocks, [Stock.reliance, Stock.tcs]);
      final rows = [
        for (final stock in order.read().stocks)
          container.read(holdingValueProvider(stock))!,
      ];
      expect(totals.read().value, rows[0].value + rows[1].value);
      expect(
        totals.read().value - totals.read().invested,
        rows[0].profit + rows[1].profit,
      );
    } finally {
      container.dispose();
    }
  });
}

ProviderContainer _container(MemoryStore store, {MockMarketFeed? feed}) =>
    ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        localStoreProvider.overrideWithValue(store),
        mockMarketFeedProvider.overrideWithValue(
          feed ?? MockMarketFeed(random: Random(2)),
        ),
      ],
    );

class _CrossingFeed extends MockMarketFeed {
  @override
  Map<Stock, Quote> nextQuotes(Map<Stock, Quote> quotes) {
    final quote = quotes[Stock.reliance]!;
    return {
      ...quotes,
      Stock.reliance: Quote(
        stock: quote.stock,
        price: quote.price + 25,
        previousPrice: quote.price,
        revision: quote.revision + 1,
      ),
    };
  }
}
