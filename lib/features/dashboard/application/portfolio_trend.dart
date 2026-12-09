import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../holdings/application/holdings_providers.dart';

final portfolioTrendProvider =
    NotifierProvider.autoDispose<PortfolioTrend, List<int>>(PortfolioTrend.new);

class PortfolioTrend extends Notifier<List<int>> {
  static const _maxPoints = 24;

  @override
  List<int> build() {
    ref.listen(portfolioTotalsProvider, (previous, next) {
      final profit = next.value - next.invested;
      if (previous?.invested != next.invested) {
        state = List.unmodifiable([profit]);
      } else if (state.last != profit) {
        final recent = state.length == _maxPoints ? state.skip(1) : state;
        state = List.unmodifiable([...recent, profit]);
      }
    });
    final totals = ref.read(portfolioTotalsProvider);
    return List.unmodifiable([totals.value - totals.invested]);
  }
}
