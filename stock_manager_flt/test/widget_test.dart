import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_manager_flt/main.dart';
import 'package:stock_manager_flt/screens/home_screen.dart';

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
}
