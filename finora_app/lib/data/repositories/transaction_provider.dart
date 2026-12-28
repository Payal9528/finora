import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.amountMinor,
    required this.isIncome,
  });

  final String id;
  final String title;
  final String category;
  final int amountMinor;
  final bool isIncome;

  String get formattedAmount {
    final amount = amountMinor / 100;
    return NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(amount);
  }
}

class TransactionNotifier extends Notifier<List<TransactionRecord>> {
  @override
  List<TransactionRecord> build() => const [];

  void add(TransactionRecord transaction) {
    state = [transaction, ...state];
  }

  void remove(String id) {
    state = state.where((transaction) => transaction.id != id).toList();
  }
}

final transactionProvider =
    NotifierProvider<TransactionNotifier, List<TransactionRecord>>(
      TransactionNotifier.new,
    );
