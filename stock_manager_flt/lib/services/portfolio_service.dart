import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/holding.dart';
import '../models/stock.dart';

class PortfolioService {
  const PortfolioService({this.auth, this.firestore});

  static const initialBalance = 100000.0;

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _database => firestore ?? FirebaseFirestore.instance;

  Stream<double> watchBalance() async* {
    final account = _accountDocument(_requireUserId());
    await _ensureAccount(account);
    yield* account.snapshots().map((snapshot) {
      final balance = snapshot.data()?['paperBalance'];
      if (balance is! num) {
        throw StateError('Paper trading balance is unavailable.');
      }
      return balance.toDouble();
    });
  }

  Stream<List<Holding>> watchHoldings() async* {
    final holdings = _database
        .collection('users')
        .doc(_requireUserId())
        .collection('holdings');
    yield* holdings.snapshots().map(
      (snapshot) => snapshot.docs
          .map((document) => Holding.fromMap(document.data()))
          .toList(growable: false),
    );
  }

  Future<void> buyStock(Stock stock, int quantity) async {
    _validateOrder(stock, quantity);
    final account = _accountDocument(_requireUserId());
    final holding = account.collection('holdings').doc(stock.symbol);

    await _database.runTransaction((transaction) async {
      final accountSnapshot = await transaction.get(account);
      final holdingSnapshot = await transaction.get(holding);
      final accountData = accountSnapshot.data();
      final balanceValue = accountData?['paperBalance'];
      final balance = balanceValue is num
          ? balanceValue.toDouble()
          : initialBalance;
      final total = stock.price * quantity;
      if (balance < total) {
        throw StateError('Insufficient paper trading cash for this order.');
      }

      final previousQuantity =
          (holdingSnapshot.data()?['quantity'] as num?)?.toInt() ?? 0;
      final previousAverage =
          (holdingSnapshot.data()?['avgPrice'] as num?)?.toDouble() ?? 0.0;
      final newQuantity = previousQuantity + quantity;
      final averagePrice =
          ((previousQuantity * previousAverage) + total) / newQuantity;

      transaction.set(account, {
        'paperBalance': balance - total,
      }, SetOptions(merge: true));
      transaction.set(holding, {
        'symbol': stock.symbol,
        'company': stock.company,
        'quantity': newQuantity,
        'avgPrice': averagePrice,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> sellStock(Stock stock, int quantity) async {
    _validateOrder(stock, quantity);
    final account = _accountDocument(_requireUserId());
    final holding = account.collection('holdings').doc(stock.symbol);

    await _database.runTransaction((transaction) async {
      final accountSnapshot = await transaction.get(account);
      final holdingSnapshot = await transaction.get(holding);
      final holdingData = holdingSnapshot.data();
      final ownedQuantity = (holdingData?['quantity'] as num?)?.toInt() ?? 0;
      if (ownedQuantity < quantity) {
        throw StateError('You do not own enough shares to sell this order.');
      }

      final accountData = accountSnapshot.data();
      final balanceValue = accountData?['paperBalance'];
      final balance = balanceValue is num
          ? balanceValue.toDouble()
          : initialBalance;
      transaction.set(account, {
        'paperBalance': balance + stock.price * quantity,
      }, SetOptions(merge: true));

      if (ownedQuantity == quantity) {
        transaction.delete(holding);
      } else {
        transaction.update(holding, {
          'quantity': ownedQuantity - quantity,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  String _requireUserId() {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Sign in to use paper trading.');
    }
    return uid;
  }

  DocumentReference<Map<String, dynamic>> _accountDocument(String uid) =>
      _database.collection('users').doc(uid);

  Future<void> _ensureAccount(DocumentReference<Map<String, dynamic>> account) {
    return _database.runTransaction((transaction) async {
      final snapshot = await transaction.get(account);
      if (snapshot.data()?['paperBalance'] is! num) {
        transaction.set(account, {
          'paperBalance': initialBalance,
        }, SetOptions(merge: true));
      }
    });
  }

  void _validateOrder(Stock stock, int quantity) {
    if (quantity <= 0) {
      throw ArgumentError.value(
        quantity,
        'quantity',
        'Must be greater than 0.',
      );
    }
    if (!stock.price.isFinite || stock.price <= 0) {
      throw ArgumentError.value(
        stock.price,
        'stock.price',
        'Must be positive.',
      );
    }
  }
}
