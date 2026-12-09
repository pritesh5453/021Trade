import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/stock.dart';
import 'market_providers.dart';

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
