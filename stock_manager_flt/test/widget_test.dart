import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_manager_flt/main.dart';
import 'package:stock_manager_flt/models/stock.dart';
import 'package:stock_manager_flt/screens/home_screen.dart';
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
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    expect(find.text('NIFTY 50'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'INFY');
    await tester.pumpAndSettle();

    expect(find.text('INFY'), findsNWidgets(2));
    expect(find.text('RELIANCE'), findsNothing);
  });

  testWidgets('watchlist updates from stock detail and opens saved stocks', (
    tester,
  ) async {
    final watchlist = _MemoryWatchlistService();
    addTearDown(watchlist.close);
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(watchlistService: watchlist)),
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

    expect(find.text('NSE sample data'), findsOneWidget);
    expect(find.text('52W Range · Mock'), findsOneWidget);

    await tester.tap(find.byTooltip('Add to watchlist'));
    await tester.pump();
    expect(find.text('RELIANCE added to watchlist'), findsOneWidget);

    await tester.tap(find.text('Buy'));
    await tester.pump();
    expect(find.text('Paper trading coming soon'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();

    expect(find.text('RELIANCE'), findsOneWidget);
  });
}
