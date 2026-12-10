import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_preference.dart';
import '../../core/money.dart';
import '../dashboard/market_data.dart';

enum OrderSide {
  buy('Buy'),
  sell('Sell');

  const OrderSide(this.label);

  final String label;
}

const maxOrderQuantity = 1000000;

int? parseOrderQuantity(String text) {
  final input = text.trim();
  if (!RegExp(r'^[0-9]+$').hasMatch(input)) return null;
  final quantity = int.tryParse(input, radix: 10);
  return quantity != null && quantity > 0 && quantity <= maxOrderQuantity
      ? quantity
      : null;
}

class TradeFailure implements Exception {
  const TradeFailure(this._message, {this.availableCash});

  final String _message;
  final int? availableCash;

  String get message => messageFor(hideBalance: false);

  String messageFor({required bool hideBalance}) {
    final cash = availableCash;
    if (cash == null || hideBalance) return _message;
    return '$_message Available cash is ${formatPaise(cash)}.';
  }
}

class Position {
  const Position({required this.quantity, required this.cost});

  final int quantity;
  final int cost;

  int get averagePrice => roundRatio(cost, quantity);

  Position? sell(int shares) {
    final remaining = quantity - shares;
    if (remaining == 0) return null;

    // Round the retained cost once, and carry it forward in paise.
    final divisor = BigInt.from(quantity);
    final retainedCost =
        (BigInt.from(cost) * BigInt.from(remaining) + divisor ~/ BigInt.two) ~/
        divisor;
    return Position(quantity: remaining, cost: retainedCost.toInt());
  }

  factory Position.fromJson(Map<String, dynamic> json) =>
      Position(quantity: json['quantity'] as int, cost: json['cost'] as int);

  Map<String, dynamic> toJson() => {'quantity': quantity, 'cost': cost};
}

class TradeOrder {
  const TradeOrder({
    required this.id,
    required this.stock,
    required this.side,
    required this.quantity,
    required this.price,
    required this.filledAt,
  });

  final int id;
  final Stock stock;
  final OrderSide side;
  final int quantity;
  final int price;
  final DateTime filledAt;

  int get value => quantity * price;

  factory TradeOrder.fromJson(Map<String, dynamic> json) => TradeOrder(
    id: json['id'] as int,
    stock: Stock.fromSymbol(json['symbol'] as String),
    side: OrderSide.values.byName(json['side'] as String),
    quantity: json['quantity'] as int,
    price: json['price'] as int,
    filledAt: DateTime.parse(json['filledAt'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': stock.symbol,
    'side': side.name,
    'quantity': quantity,
    'price': price,
    'filledAt': filledAt.toUtc().toIso8601String(),
  };
}

class TradingAccount {
  TradingAccount({
    required this.cash,
    required Map<Stock, Position> positions,
    required List<TradeOrder> orders,
  }) : positions = Map.unmodifiable(positions),
       orders = List.unmodifiable(orders);

  factory TradingAccount.fresh() =>
      TradingAccount(cash: 25000000, positions: {}, orders: []);

  final int cash;
  final Map<Stock, Position> positions;
  final List<TradeOrder> orders;

  String? validate({
    required Stock stock,
    required OrderSide side,
    required int? quantity,
    required int price,
  }) => _validate(
    stock: stock,
    side: side,
    quantity: quantity,
    price: price,
  )?.message;

  TradeFailure? _validate({
    required Stock stock,
    required OrderSide side,
    required int? quantity,
    required int price,
  }) {
    if (quantity == null || quantity < 1 || quantity > maxOrderQuantity) {
      return const TradeFailure(
        'Enter a whole quantity between 1 and 10,00,000.',
      );
    }
    final available = positions[stock]?.quantity ?? 0;
    if (side == OrderSide.sell && quantity > available) {
      return TradeFailure(
        available == 0
            ? 'You do not own any ${stock.symbol} shares.'
            : 'You can sell up to $available shares.',
      );
    }
    if (side == OrderSide.buy && quantity * price > cash) {
      return TradeFailure('Insufficient funds.', availableCash: cash);
    }
    return null;
  }

  TradingAccount fill(TradeOrder order) {
    final error = _validate(
      stock: order.stock,
      side: order.side,
      quantity: order.quantity,
      price: order.price,
    );
    if (error != null) throw error;

    final nextPositions = {...positions};
    final current = positions[order.stock];
    final isBuy = order.side == OrderSide.buy;
    if (isBuy) {
      nextPositions[order.stock] = Position(
        quantity: (current?.quantity ?? 0) + order.quantity,
        cost: (current?.cost ?? 0) + order.value,
      );
    } else {
      final remaining = current!.sell(order.quantity);
      if (remaining == null) {
        nextPositions.remove(order.stock);
      } else {
        nextPositions[order.stock] = remaining;
      }
    }
    return TradingAccount(
      cash: cash + (isBuy ? -order.value : order.value),
      positions: nextPositions,
      orders: [order, ...orders],
    );
  }

  factory TradingAccount.fromJson(Map<String, dynamic> json) {
    final positions = json['positions'] as Map<String, dynamic>;
    return TradingAccount(
      cash: json['cash'] as int,
      positions: {
        for (final entry in positions.entries)
          Stock.fromSymbol(entry.key): Position.fromJson(
            entry.value as Map<String, dynamic>,
          ),
      },
      orders: [
        for (final order in json['orders'] as List<dynamic>)
          TradeOrder.fromJson(order as Map<String, dynamic>),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'cash': cash,
    'positions': {
      for (final entry in positions.entries)
        entry.key.symbol: entry.value.toJson(),
    },
    'orders': orders.map((order) => order.toJson()).toList(),
  };
}

final tradingProvider =
    AsyncNotifierProvider<TradingController, TradingAccount>(
      TradingController.new,
    );

class TradingController extends AsyncNotifier<TradingAccount> {
  static const storageKey = 'marketline.account.v1';
  bool _saving = false;

  @override
  Future<TradingAccount> build() async {
    final stored = await ref.watch(localStoreProvider).read(storageKey);
    return stored == null
        ? TradingAccount.fresh()
        : TradingAccount.fromJson(stored);
  }

  Future<TradeOrder> submit({
    required Stock stock,
    required OrderSide side,
    required int quantity,
  }) async {
    final account = state.value;
    if (account == null) {
      throw const TradeFailure('Your trading account is unavailable.');
    }
    if (_saving) {
      throw const TradeFailure('An order is already being saved.');
    }

    // Read the canonical LTP and validate synchronously before the first await.
    final order = TradeOrder(
      id: (account.orders.firstOrNull?.id ?? 0) + 1,
      stock: stock,
      side: side,
      quantity: quantity,
      price: ref.read(marketProvider)[stock]!.price,
      filledAt: DateTime.now().toUtc(),
    );
    final next = account.fill(order);
    _saving = true;
    try {
      // Cash, positions and history are committed together in one local record.
      await ref.read(localStoreProvider).write(storageKey, next.toJson());
      state = AsyncData(next);
      return order;
    } catch (_) {
      throw const TradeFailure('Could not save the order. Please try again.');
    } finally {
      _saving = false;
    }
  }
}
