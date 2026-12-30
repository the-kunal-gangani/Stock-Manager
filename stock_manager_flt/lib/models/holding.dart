import 'package:cloud_firestore/cloud_firestore.dart';

class Holding {
  const Holding({
    required this.symbol,
    required this.company,
    required this.quantity,
    required this.avgPrice,
    this.updatedAt,
  });

  final String symbol;
  final String company;
  final int quantity;
  final double avgPrice;
  final DateTime? updatedAt;

  factory Holding.fromMap(Map<String, dynamic> data) {
    final updatedAt = data['updatedAt'];
    return Holding(
      symbol: data['symbol'] as String,
      company: data['company'] as String,
      quantity: (data['quantity'] as num).toInt(),
      avgPrice: (data['avgPrice'] as num).toDouble(),
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : null,
    );
  }
}
