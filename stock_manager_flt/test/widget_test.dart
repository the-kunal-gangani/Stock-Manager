import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_manager_flt/main.dart';
import 'package:stock_manager_flt/models/holding.dart';
import 'package:stock_manager_flt/models/stock.dart';
import 'package:stock_manager_flt/repositories/stock_repository.dart';
import 'package:stock_manager_flt/screens/home_screen.dart';
import 'package:stock_manager_flt/services/portfolio_service.dart';
import 'package:stock_manager_flt/services/watchlist_service.dart';

class _MemoryWatchlistService extends WatchlistService {
  final _controller = StreamController<Set<String>>.broadcast(sync: true);
  final _symbols = <String>{};

  @override
  Stream<Set<String>> watchSymbols() => Stream<Set<String>>.multi((controller) {
    controller.add(Set<String>.of(_symbols));
    final subscription = _controller.stream.listen(controller.add);
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<bool> toggleStock(
    Stock stock, {
    required bool isCurrentlySaved,
  }) async {
    if (isCurrentlySaved) {
      _symbols.remove(stock.symbol);
    } else {
      _symbols.add(stock.symbol);
    }
    _controller.add(Set<String>.of(_symbols));
    return !isCurrentlySaved;
  }

  Future<void> close() => _controller.close();
}

class _MemoryPortfolioService extends PortfolioService {
  @override
  Stream<double> watchBalance() => Stream<double>.value(100000);

  @override
  Stream<List<Holding>> watchHoldings() => Stream<List<Holding>>.value([]);

  @override
  Future<void> buyStock(Stock stock, int quantity) async {}

  @override
  Future<void> sellStock(Stock stock, int quantity) async {}
}

void main() {
  testWidgets('splash screen opens welcome and account creation', (
    tester,
  ) async {
    await tester.pumpWidget(
      const StockMasterApp(authStateChanges: Stream<User?>.empty()),
    );
    await tester.pump(const Duration(seconds: 4));

    expect(find.text('Your money,\nyour moves'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('home screen filters mock stocks by symbol', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(stockRepository: const MockStockRepository()),
      ),
    );

    expect(find.text('NIFTY 50'), findsOneWidget);
    expect(find.text('Mock Fallback'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'INFY');
    await tester.pumpAndSettle();

    expect(find.text('INFY'), findsNWidgets(2));
    expect(find.text('RELIANCE'), findsNothing);
  });

  testWidgets('watchlist updates from stock detail and opens saved stocks', (
    tester,
  ) async {
    final watchlist = _MemoryWatchlistService();
    final portfolio = _MemoryPortfolioService();
    addTearDown(watchlist.close);
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          stockRepository: const MockStockRepository(),
          watchlistService: watchlist,
          portfolioService: portfolio,
        ),
      ),
    );

    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No stocks in your watchlist yet — tap the bookmark icon on any stock to save it',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Markets'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('RELIANCE').first);
    await tester.pumpAndSettle();

    expect(find.text('NSE market data'), findsOneWidget);
    expect(find.text('52W Range · Mock'), findsOneWidget);

    await tester.tap(find.byTooltip('Add to watchlist'));
    await tester.pump();
    expect(find.text('RELIANCE added to watchlist'), findsOneWidget);

    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(find.text('Buy RELIANCE'), findsOneWidget);
    expect(find.text('Estimated order total'), findsOneWidget);
    expect(find.text('Confirm Buy'), findsOneWidget);
    await tester.tap(find.text('Confirm Buy'));
    await tester.pumpAndSettle();
    expect(find.text('RELIANCE buy order placed'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();

    expect(find.text('RELIANCE'), findsOneWidget);
  });
}
