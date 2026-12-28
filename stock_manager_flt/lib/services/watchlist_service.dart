import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/stock.dart';

class WatchlistService {
  const WatchlistService({this.auth, this.firestore});

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _database => firestore ?? FirebaseFirestore.instance;

  Stream<Set<String>> watchSymbols() {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) return Stream<Set<String>>.value(<String>{});

    return _database
        .collection('users')
        .doc(uid)
        .collection('watchlist')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((document) => document.id).toSet());
  }

  Future<bool> toggleStock(
    Stock stock, {
    required bool isCurrentlySaved,
  }) async {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Sign in to manage your watchlist.');
    }

    final document = _database
        .collection('users')
        .doc(uid)
        .collection('watchlist')
        .doc(stock.symbol);
    if (isCurrentlySaved) {
      await document.delete();
      return false;
    }

    await document.set({
      'symbol': stock.symbol,
      'company': stock.company,
      'addedAt': FieldValue.serverTimestamp(),
    });
    return true;
  }
}
