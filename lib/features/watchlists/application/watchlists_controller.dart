import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local_store.dart';
import '../../market/domain/stock.dart';
import '../domain/watchlist.dart';

final watchlistsProvider =
    AsyncNotifierProvider<WatchlistsController, List<Watchlist>>(
      WatchlistsController.new,
    );

class WatchlistsController extends AsyncNotifier<List<Watchlist>> {
  static const storageKey = 'marketline.watchlists.v1';
  static const maxNameLength = 24;
  bool _saving = false;

  @override
  Future<List<Watchlist>> build() async {
    final stored = await ref.watch(localStoreProvider).read(storageKey);
    if (stored == null) {
      return List.unmodifiable([
        Watchlist(
          id: 1,
          name: 'My Watchlist',
          stocks: [
            Stock.reliance,
            Stock.hdfcBank,
            Stock.sbin,
            Stock.itc,
            Stock.axisBank,
          ],
        ),
        Watchlist(
          id: 2,
          name: 'Banking',
          stocks: [Stock.hdfcBank, Stock.iciciBank, Stock.sbin, Stock.axisBank],
        ),
        Watchlist(id: 3, name: 'IT', stocks: [Stock.tcs, Stock.infy]),
      ]);
    }
    return List.unmodifiable(
      (stored['lists'] as List<dynamic>).map(
        (list) => Watchlist.fromJson(list as Map<String, dynamic>),
      ),
    );
  }

  Future<int> create(String name) async {
    late int id;
    await _edit((lists) {
      final cleanName = _validateName(lists, name);
      id = lists.fold(0, (highest, list) => max(highest, list.id)) + 1;
      return [...lists, Watchlist(id: id, name: cleanName, stocks: [])];
    });
    return id;
  }

  Future<void> rename(int id, String name) => _edit((lists) {
    final cleanName = _validateName(lists, name, exceptId: id);
    return _replace(lists, id, (list) => list.copyWith(name: cleanName));
  });

  Future<void> delete(int id) =>
      _edit((lists) => lists.where((list) => list.id != id));

  Future<void> addStocks(int id, Iterable<Stock> stocks) => _edit(
    (lists) => _replace(
      lists,
      id,
      (list) => list.copyWith(stocks: {...list.stocks, ...stocks}),
    ),
  );

  Future<void> removeStock(int id, Stock stock) => _edit(
    (lists) => _replace(
      lists,
      id,
      (list) =>
          list.copyWith(stocks: list.stocks.where((item) => item != stock)),
    ),
  );

  Future<void> reorder(int id, int oldIndex, int newIndex) => _edit(
    (lists) => _replace(lists, id, (list) {
      final stocks = [...list.stocks];
      final moved = stocks.removeAt(oldIndex);
      stocks.insert(newIndex, moved);
      return list.copyWith(stocks: stocks);
    }),
  );

  Iterable<Watchlist> _replace(
    List<Watchlist> lists,
    int id,
    Watchlist Function(Watchlist) replace,
  ) {
    if (!lists.any((list) => list.id == id)) {
      throw const WatchlistFailure('This watchlist has been deleted.');
    }
    return lists.map((list) => list.id == id ? replace(list) : list);
  }

  String _validateName(List<Watchlist> lists, String name, {int? exceptId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > maxNameLength) {
      throw const WatchlistFailure('Enter a name of up to 24 characters.');
    }
    if (lists.any(
      (list) =>
          list.id != exceptId &&
          list.name.toLowerCase() == trimmed.toLowerCase(),
    )) {
      throw const WatchlistFailure(
        'A watchlist with this name already exists.',
      );
    }
    return trimmed;
  }

  Future<void> _edit(
    Iterable<Watchlist> Function(List<Watchlist>) change,
  ) async {
    final lists = state.value;
    if (lists == null || _saving) {
      throw const WatchlistFailure('Please wait for your watchlists to save.');
    }
    final next = List<Watchlist>.unmodifiable(change(lists));
    _saving = true;
    try {
      await ref.read(localStoreProvider).write(storageKey, {
        'lists': next.map((list) => list.toJson()).toList(),
      });
      state = AsyncData(next);
    } catch (_) {
      throw const WatchlistFailure('Could not save the watchlist. Try again.');
    } finally {
      _saving = false;
    }
  }
}
