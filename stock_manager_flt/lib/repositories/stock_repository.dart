import '../models/stock.dart';

abstract interface class StockRepository {
  List<Stock> getStocks();
}

class MockStockRepository implements StockRepository {
  const MockStockRepository();

  static const _stocks = <Stock>[
    Stock(
      symbol: 'RELIANCE',
      company: 'Reliance Industries',
      price: 2948.35,
      change: 32.60,
      changePercent: 1.12,
      sparkline: [12, 14, 11, 17, 15, 20, 18, 24, 21, 28],
    ),
    Stock(
      symbol: 'HDFCBANK',
      company: 'HDFC Bank',
      price: 1712.80,
      change: -8.45,
      changePercent: -0.49,
      sparkline: [25, 22, 24, 18, 21, 16, 20, 15, 17, 12],
    ),
    Stock(
      symbol: 'TCS',
      company: 'Tata Consultancy Services',
      price: 3864.25,
      change: 41.15,
      changePercent: 1.08,
      sparkline: [10, 14, 12, 19, 17, 16, 22, 20, 26, 29],
    ),
    Stock(
      symbol: 'TATAMOTORS',
      company: 'Tata Motors',
      price: 982.60,
      change: 14.30,
      changePercent: 1.48,
      sparkline: [11, 9, 14, 12, 18, 16, 22, 19, 25, 27],
    ),
    Stock(
      symbol: 'INFY',
      company: 'Infosys',
      price: 1488.90,
      change: -12.10,
      changePercent: -0.81,
      sparkline: [26, 23, 24, 20, 22, 17, 20, 15, 16, 11],
    ),
    Stock(
      symbol: 'ICICIBANK',
      company: 'ICICI Bank',
      price: 1242.15,
      change: 6.85,
      changePercent: 0.55,
      sparkline: [12, 16, 14, 18, 17, 22, 19, 23, 21, 26],
    ),
    Stock(
      symbol: 'SBIN',
      company: 'State Bank of India',
      price: 821.45,
      change: 9.20,
      changePercent: 1.13,
      sparkline: [9, 12, 11, 16, 14, 20, 17, 21, 23, 27],
    ),
    Stock(
      symbol: 'ITC',
      company: 'ITC Limited',
      price: 438.70,
      change: -2.35,
      changePercent: -0.53,
      sparkline: [23, 22, 19, 21, 18, 20, 16, 18, 13, 12],
    ),
  ];

  @override
  List<Stock> getStocks() => _stocks;
}
