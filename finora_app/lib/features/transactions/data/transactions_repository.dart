import '../../../core/network/api_client.dart';

class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.title,
    required this.amountInr,
    required this.entryType,
    required this.paymentRail,
    required this.occurredAt,
    this.accountId = '',
    this.category = 'General',
    this.utrRef = '',
    this.notes = '',
  });

  final String id;
  final String title;
  final double amountInr;
  final String entryType;
  final String paymentRail;
  final String occurredAt;
  final String accountId;
  final String category;
  final String utrRef;
  final String notes;

  bool get isCredit => entryType.toUpperCase() == 'CREDIT';

  factory LedgerTransaction.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount_inr'] ?? json['amount'] ?? 0;
    final parsedAmount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount.toString()) ?? 0.0;

    return LedgerTransaction(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['merchant'] ?? 'Ledger Entry').toString(),
      amountInr: parsedAmount,
      entryType: (json['entry_type'] ?? json['type'] ?? 'DEBIT').toString(),
      paymentRail: (json['payment_rail'] ?? json['rail'] ?? 'UPI').toString(),
      occurredAt: (json['occurred_at'] ?? json['created_at'] ?? '').toString(),
      accountId: (json['account_id'] ?? json['account'] ?? '').toString(),
      category: (json['category'] ?? 'General').toString(),
      utrRef: (json['utr_ref'] ?? json['utr'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'title': title.trim(),
      'amount_inr': amountInr,
      'entry_type': entryType.toUpperCase(),
      'payment_rail': paymentRail.toUpperCase(),
      if (accountId.trim().isNotEmpty) 'account_id': accountId.trim(),
      'category': category.trim(),
      if (utrRef.trim().isNotEmpty) 'utr_ref': utrRef.trim(),
      if (notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
  }
}

class TransactionsFilter {
  const TransactionsFilter({
    this.entryType,
    this.paymentRail,
    this.accountId,
    this.search = '',
  });

  final String? entryType;
  final String? paymentRail;
  final String? accountId;
  final String search;

  Map<String, dynamic> toQueryParameters() {
    return {
      if (entryType != null && entryType!.isNotEmpty) 'type': entryType,
      if (paymentRail != null && paymentRail!.isNotEmpty) 'rail': paymentRail,
      if (accountId != null && accountId!.isNotEmpty) 'account': accountId,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    };
  }

  @override
  bool operator ==(Object other) {
    return other is TransactionsFilter &&
        other.entryType == entryType &&
        other.paymentRail == paymentRail &&
        other.accountId == accountId &&
        other.search == search;
  }

  @override
  int get hashCode => Object.hash(entryType, paymentRail, accountId, search);
}

class TransactionsRepository {
  const TransactionsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<LedgerTransaction>> fetchTransactions({
    TransactionsFilter filter = const TransactionsFilter(),
  }) async {
    final res = await _apiClient.get<dynamic>(
      '/transactions/',
      queryParameters: filter.toQueryParameters(),
    );
    final data = res.data;

    final List<dynamic> rawList;
    if (data is List<dynamic>) {
      rawList = data;
    } else if (data is Map<String, dynamic> && data['results'] is List<dynamic>) {
      rawList = data['results'] as List<dynamic>;
    } else {
      rawList = const <dynamic>[];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(LedgerTransaction.fromJson)
        .toList();
  }

  Future<LedgerTransaction> createTransaction(LedgerTransaction tx) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/transactions/',
      data: tx.toCreatePayload(),
    );
    return LedgerTransaction.fromJson(res.data ?? const <String, dynamic>{});
  }

  Future<void> deleteTransaction(String transactionId) async {
    await _apiClient.delete<void>('/transactions/$transactionId/');
  }
}