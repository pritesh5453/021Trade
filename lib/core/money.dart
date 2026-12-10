/// Trading amounts and prices are stored as whole paise.
String formatPaise(int paise, {bool signed = false, bool currency = true}) {
  final sign = paise < 0 ? '−' : (signed && paise > 0 ? '+' : '');
  final amount = paise.abs();
  final whole = (amount ~/ 100).toString();
  final buffer = StringBuffer();
  final firstComma = whole.length - 3;
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && i <= firstComma && (firstComma - i).isEven) {
      buffer.write(',');
    }
    buffer.write(whole[i]);
  }
  final fraction = (amount % 100).toString().padLeft(2, '0');
  return '$sign${currency ? '₹' : ''}$buffer.$fraction';
}

String formatCashBalance(int? cash, {required bool hidden}) {
  if (hidden) return 'Hidden';
  return cash == null ? '—' : formatPaise(cash);
}

int roundRatio(int numerator, int denominator) {
  assert(denominator > 0);
  final rounded = (numerator.abs() + denominator ~/ 2) ~/ denominator;
  return numerator.isNegative ? -rounded : rounded;
}

String formatPercent(int change, int basis) {
  final hundredths = basis == 0 ? 0 : roundRatio(change * 10000, basis);
  return '${formatPaise(hundredths, signed: true, currency: false)}%';
}
