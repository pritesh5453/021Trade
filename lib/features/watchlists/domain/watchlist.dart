import '../../market/domain/stock.dart';

class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required Iterable<Stock> stocks,
  }) : stocks = List.unmodifiable(stocks);

  final int id;
  final String name;
  final List<Stock> stocks;

  Watchlist copyWith({String? name, Iterable<Stock>? stocks}) =>
      Watchlist(id: id, name: name ?? this.name, stocks: stocks ?? this.stocks);

  factory Watchlist.fromJson(Map<String, dynamic> json) => Watchlist(
    id: json['id'] as int,
    name: json['name'] as String,
    stocks: (json['stocks'] as List<dynamic>).cast<String>().map(
      Stock.fromSymbol,
    ),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'stocks': stocks.map((stock) => stock.symbol).toList(),
  };
}

class WatchlistFailure implements Exception {
  const WatchlistFailure(this.message);

  final String message;
}
