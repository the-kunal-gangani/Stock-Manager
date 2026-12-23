class Stock {
  const Stock({
    required this.symbol,
    required this.company,
    required this.price,
    required this.change,
    required this.changePercent,
    required this.sparkline,
  });

  final String symbol;
  final String company;
  final double price;
  final double change;
  final double changePercent;
  final List<double> sparkline;

  bool get isPositive => change >= 0;
}
