import '../../../core/network/api_client.dart';

class BankAccount {
  const BankAccount({
    required this.id,
    required this.bankName,
    required this.accountType,
    required this.maskedNumber,
    required this.balanceInr,
    this.ifsc = '',
    this.upiId = '',
    this.isPrimary = false,
  });

  final String id;
  final String bankName;
  final String accountType;
  final String maskedNumber;
  final double balanceInr;
  final String ifsc;
  final String upiId;
  final bool isPrimary;

  factory BankAccount.fromJson(Map<String, dynamic> json) {
    final rawBalance = json['balance_inr'] ?? json['balance'] ?? 0;
    final parsedBalance = rawBalance is num
        ? rawBalance.toDouble()
        : double.tryParse(rawBalance.toString()) ?? 0.0;

    return BankAccount(
      id: (json['id'] ?? '').toString(),
      bankName: (json['bank_name'] ?? json['name'] ?? 'Bank Account').toString(),
      accountType: (json['account_type'] ?? 'SAVINGS').toString(),
      maskedNumber: (json['masked_number'] ?? json['account_mask'] ?? 'â€¢â€¢â€¢â€¢ 0000').toString(),
      balanceInr: parsedBalance,
      ifsc: (json['ifsc'] ?? '').toString(),
      upiId: (json['upi_id'] ?? '').toString(),
      isPrimary: json['is_primary'] == true,
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'bank_name': bankName.trim(),
      'account_type': accountType,
      'masked_number': maskedNumber.trim(),
      'balance_inr': balanceInr,
      'ifsc': ifsc.trim().toUpperCase(),
      'upi_id': upiId.trim(),
      'is_primary': isPrimary,
    };
  }
}

class AccountsRepository {
  const AccountsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<BankAccount>> fetchAccounts() async {
    final res = await _apiClient.get<dynamic>('/accounts/');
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
        .map(BankAccount.fromJson)
        .toList();
  }

  Future<BankAccount> createAccount(BankAccount account) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/accounts/',
      data: account.toCreatePayload(),
    );
    return BankAccount.fromJson(res.data ?? const <String, dynamic>{});
  }

  Future<BankAccount> setPrimaryAccount(String accountId) async {
    final res = await _apiClient.patch<Map<String, dynamic>>(
      '/accounts/$accountId/',
      data: {'is_primary': true},
    );
    return BankAccount.fromJson(res.data ?? const <String, dynamic>{});
  }

  Future<void> deleteAccount(String accountId) async {
    await _apiClient.delete<void>('/accounts/$accountId/');
  }
}