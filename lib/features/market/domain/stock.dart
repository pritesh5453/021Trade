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
