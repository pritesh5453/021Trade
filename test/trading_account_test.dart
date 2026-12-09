import 'package:assignment/core/money.dart';
import 'package:assignment/features/market/domain/stock.dart';
import 'package:assignment/features/trading/domain/trading_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('weighted cost, partial sale and final cash preserve paise', () {
    var account = TradingAccount(cash: 100000, positions: {}, orders: []);
    account = account.fill(_order(1, OrderSide.buy, 3, 10001));
    account = account.fill(_order(2, OrderSide.buy, 2, 10002));

    expect(account.cash, 49993);
    final position = account.positions[Stock.infy]!;
    expect(position.quantity, 5);
    expect(position.cost, 50007);
    expect(position.averagePrice, 10001);

    account = account.fill(_order(3, OrderSide.sell, 2, 11000));
    expect(account.cash, 71993);
    expect(account.positions[Stock.infy]!.cost, 30004);

    account = account.fill(_order(4, OrderSide.sell, 3, 11000));
    expect(account.positions, isEmpty);
    expect(account.cash, 104993);
    expect(account.orders.map((order) => order.id), [4, 3, 2, 1]);
  });

  test('invalid orders are rejected and leave account unchanged', () {
    final account = TradingAccount(cash: 10000, positions: {}, orders: []);
    expect(
      () => account.fill(_order(1, OrderSide.buy, 1, 10001)),
      throwsA(isA<TradeFailure>()),
    );
    expect(
      () => account.fill(_order(1, OrderSide.sell, 1, 9999)),
      throwsA(isA<TradeFailure>()),
    );
    expect(account.cash, 10000);
    expect(account.orders, isEmpty);
  });

  test('only positive whole quantities are accepted', () {
    for (final value in ['1.5', '-1', '0', '', 'abc', '0x10', '1000001']) {
      expect(parseOrderQuantity(value), isNull, reason: value);
    }
    expect(parseOrderQuantity(' 007 '), 7);
    expect(parseOrderQuantity('1000000'), maxOrderQuantity);
  });

  test('INR grouping, sign and percentage rounding are exact', () {
    expect(formatPaise(25000000), '₹2,50,000.00');
    expect(formatPaise(-123), '−₹1.23');
    expect(formatPaise(1, signed: true), '+₹0.01');
    expect(formatPercent(-1, 32), '−3.13%');
    expect(formatPercent(0, 0), '0.00%');
  });
}

TradeOrder _order(int id, OrderSide side, int quantity, int price) =>
    TradeOrder(
      id: id,
      stock: Stock.infy,
      side: side,
      quantity: quantity,
      price: price,
      filledAt: DateTime.utc(2026),
    );
