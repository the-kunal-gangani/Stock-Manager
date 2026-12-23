import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_manager_flt/main.dart';
import 'package:stock_manager_flt/screens/home_screen.dart';

void main() {
  testWidgets('welcome screen opens account creation', (tester) async {
    await tester.pumpWidget(const StockMasterApp());

    expect(find.text('Trade. Track. Grow.'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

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
