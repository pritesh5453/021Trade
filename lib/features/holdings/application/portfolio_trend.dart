import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'holdings_providers.dart';

final portfolioTrendProvider =
    NotifierProvider.autoDispose<PortfolioTrend, List<int>>(PortfolioTrend.new);

class PortfolioTrend extends Notifier<List<int>> {
  static const _maxPoints = 24;
  int? _invested;
  List<int> _points = const [];

  @override
  List<int> build() {
    final totals = ref.watch(portfolioTotalsProvider);
    final profit = totals.value - totals.invested;
    if (_invested != totals.invested) {
      _invested = totals.invested;
      _points = List.unmodifiable([profit]);
    } else if (_points.last != profit) {
      final recent = _points.length == _maxPoints ? _points.skip(1) : _points;
      _points = List.unmodifiable([...recent, profit]);
    }
    return _points;
  }
}
