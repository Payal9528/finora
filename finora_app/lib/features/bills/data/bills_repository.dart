import '../../../core/network/api_client.dart';

Map<String, dynamic> _asStringMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> _asMapList(Object? value) {
  final List<dynamic> raw;
  if (value is List) {
    raw = value;
  } else if (value is Map && value['results'] is List) {
    raw = value['results'] as List;
  } else {
    raw = const <dynamic>[];
  }
  return raw.map(_asStringMap).toList();
}

class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.billerName,
    required this.amountInr,
    required this.dueDate,
    required this.frequency,
    this.autopayEnabled = false,
    this.accountMask = '',
    this.category = 'Utilities',
    this.isPaid = false,
  });

  final String id;
  final String billerName;
  final double amountInr;
  final String dueDate;
  final String frequency; // MONTHLY | QUARTERLY | YEARLY
  final bool autopayEnabled;
  final String accountMask;
  final String category;
  final bool isPaid;

  factory RecurringBill.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount_inr'] ?? json['amount'] ?? 0;
    final parsedAmount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount.toString()) ?? 0.0;

    return RecurringBill(
      id: (json['id'] ?? '').toString(),
      billerName:
          (json['biller_name'] ?? json['title'] ?? 'Recurring Bill').toString(),
      amountInr: parsedAmount,
      dueDate: (json['due_date'] ?? '').toString(),
      frequency: (json['frequency'] ?? 'MONTHLY').toString(),
      autopayEnabled: json['autopay_enabled'] == true,
      accountMask: (json['account_mask'] ?? '').toString(),
      category: (json['category'] ?? 'Utilities').toString(),
      isPaid: json['is_paid'] == true,
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'biller_name': billerName.trim(),
      'amount_inr': amountInr,
      'due_date': dueDate.trim(),
      'frequency': frequency.toUpperCase(),
      'autopay_enabled': autopayEnabled,
      'category': category.trim(),
    };
  }
}

class BillsRepository {
  const BillsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<RecurringBill>> fetchBills() async {
    final res = await _apiClient.get('/bills/');
    return _asMapList(res.data).map(RecurringBill.fromJson).toList();
  }

  Future<RecurringBill> createBill(RecurringBill bill) async {
    final res = await _apiClient.post(
      '/bills/',
      data: bill.toCreatePayload(),
    );
    return RecurringBill.fromJson(_asStringMap(res.data));
  }

  Future<RecurringBill> toggleAutoPay({
    required String billId,
    required bool enabled,
  }) async {
    final res = await _apiClient.patch(
      '/bills/$billId/',
      data: {'autopay_enabled': enabled},
    );
    return RecurringBill.fromJson(_asStringMap(res.data));
  }

  Future<RecurringBill> markPaid(String billId) async {
    final res = await _apiClient.patch(
      '/bills/$billId/',
      data: {'is_paid': true},
    );
    return RecurringBill.fromJson(_asStringMap(res.data));
  }
}
