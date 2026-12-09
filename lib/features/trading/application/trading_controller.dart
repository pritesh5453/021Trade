import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local_store.dart';
import '../../market/application/market_providers.dart';
import '../../market/domain/stock.dart';
import '../domain/trading_account.dart';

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
