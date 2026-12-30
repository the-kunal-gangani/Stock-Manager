import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stock_manager_flt/repositories/stock_repository.dart';

void main() {
  test(
    'API repository loads live stocks, indices, and candle closes',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return switch (request.url.path) {
          '/stocks' => http.Response(
            jsonEncode([
              {
                'symbol': 'RELIANCE',
                'company': 'Reliance Industries',
                'price': 3000,
                'change': 25,
                'changePercent': 0.84,
                'sparkline': [2980, 3000],
              },
            ]),
            200,
          ),
          '/indices' => http.Response(
            jsonEncode([
              {'symbol': 'NIFTY 50', 'price': 22500, 'changePercent': 0.5},
            ]),
            200,
          ),
          '/candles/RELIANCE' => http.Response(
            jsonEncode([
              {'close': 2990},
              {'close': 3000},
            ]),
            200,
          ),
          _ => http.Response('', 404),
        };
      });
      addTearDown(client.close);
      final repository = ApiStockRepository(
        client: client,
        baseUrl: 'http://localhost:8000',
      );

      expect(await repository.refresh(), isTrue);
      expect(repository.isLive, isTrue);
      expect(repository.getStocks().single.price, 3000);
      expect(repository.getIndices().single.value, 22500);
      expect(await repository.getCandles('RELIANCE', '1D'), [2990, 3000]);
      expect(requests.last.url.queryParameters['timeframe'], '1D');
    },
  );

  test(
    'API repository falls back to mock data when server returns an error',
    () async {
      final client = MockClient((_) async => http.Response('unavailable', 503));
      addTearDown(client.close);
      final repository = ApiStockRepository(
        client: client,
        baseUrl: 'http://localhost:8000',
      );

      expect(await repository.refresh(), isFalse);
      expect(repository.isLive, isFalse);
      expect(repository.getStocks(), hasLength(8));
      expect(repository.getIndices(), hasLength(2));
    },
  );
}
