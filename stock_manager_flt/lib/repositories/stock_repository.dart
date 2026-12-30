import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../models/stock.dart';

abstract interface class StockRepository {
  List<Stock> getStocks();

  List<MarketIndex> getIndices();

  bool get isLive;

  Future<bool> refresh();

  Future<List<double>> getCandles(String symbol, String timeframe);
}

class MarketIndex {
  const MarketIndex({
    required this.symbol,
    required this.value,
    required this.changePercent,
  });

  final String symbol;
  final double value;
  final double changePercent;
}

class MockStockRepository implements StockRepository {
  const MockStockRepository();

  static const _indices = [
    MarketIndex(symbol: 'NIFTY 50', value: 22493.55, changePercent: 0.68),
    MarketIndex(symbol: 'SENSEX', value: 74005.94, changePercent: 0.54),
  ];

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

  @override
  List<MarketIndex> getIndices() => _indices;

  @override
  bool get isLive => false;

  @override
  Future<bool> refresh() async => false;

  @override
  Future<List<double>> getCandles(String symbol, String timeframe) async => [];
}

class ApiStockRepository implements StockRepository {
  ApiStockRepository({this.client, this.baseUrl = ApiConfig.baseUrl});

  static final http.Client _sharedClient = http.Client();
  static const _requestTimeout = Duration(seconds: 6);

  final http.Client? client;
  final String baseUrl;
  final MockStockRepository _fallback = const MockStockRepository();

  List<Stock> _stocks = MockStockRepository._stocks;
  List<MarketIndex> _indices = MockStockRepository._indices;
  bool _isLive = false;

  @override
  List<Stock> getStocks() => _stocks;

  @override
  List<MarketIndex> getIndices() => _indices;

  @override
  bool get isLive => _isLive;

  http.Client get _httpClient => client ?? _sharedClient;

  @override
  Future<bool> refresh() async {
    try {
      final responses = await Future.wait<Object>([
        _getJson('/stocks'),
        _getJson('/indices'),
      ]);
      final stocks = _parseStocks(responses[0]);
      final indices = _parseIndices(responses[1]);
      if (stocks.isEmpty || indices.isEmpty) {
        throw const FormatException('The market API returned empty data.');
      }
      _stocks = stocks;
      _indices = indices;
      _isLive = true;
      return true;
    } on Object catch (error) {
      debugPrint('Market API unavailable; using mock data: $error');
      _stocks = _fallback.getStocks();
      _indices = _fallback.getIndices();
      _isLive = false;
      return false;
    }
  }

  @override
  Future<List<double>> getCandles(String symbol, String timeframe) async {
    final uri = Uri.parse('$baseUrl/candles/${Uri.encodeComponent(symbol)}')
        .replace(queryParameters: {'timeframe': timeframe});
    final body = await _getJsonUri(uri);
    if (body is! List) {
      throw const FormatException('The candle API response must be a list.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid candle in API response.');
          }
          return _number(item['close'], 'close');
        })
        .toList(growable: false);
  }

  Future<Object> _getJson(String path) =>
      _getJsonUri(Uri.parse('$baseUrl$path'));

  Future<Object> _getJsonUri(Uri uri) async {
    final response = await _httpClient.get(uri).timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Market API returned HTTP ${response.statusCode}.');
    }
    return jsonDecode(response.body) as Object;
  }

  List<Stock> _parseStocks(Object body) {
    if (body is! List) {
      throw const FormatException('The stock API response must be a list.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid stock in API response.');
          }
          final sparkline = item['sparkline'];
          if (sparkline is! List) {
            throw const FormatException('Stock sparkline must be a list.');
          }
          return Stock(
            symbol: _string(item['symbol'], 'symbol'),
            company: _string(item['company'], 'company'),
            price: _number(item['price'], 'price'),
            change: _number(item['change'], 'change'),
            changePercent: _number(item['changePercent'], 'changePercent'),
            sparkline: sparkline
                .map((value) => _number(value, 'sparkline'))
                .toList(growable: false),
          );
        })
        .toList(growable: false);
  }

  List<MarketIndex> _parseIndices(Object body) {
    if (body is! List) {
      throw const FormatException('The index API response must be a list.');
    }
    return body
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid index in API response.');
          }
          return MarketIndex(
            symbol: _string(item['symbol'], 'symbol'),
            value: _number(item['price'], 'price'),
            changePercent: _number(item['changePercent'], 'changePercent'),
          );
        })
        .toList(growable: false);
  }

  static String _string(Object? value, String field) {
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Invalid $field in market API response.');
  }

  static double _number(Object? value, String field) {
    if (value is num) return value.toDouble();
    throw FormatException('Invalid $field in market API response.');
  }
}
