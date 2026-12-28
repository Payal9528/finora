import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../data/accounts_repository.dart';

final accountsRepositoryProvider = Provider<AccountsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AccountsRepository(apiClient);
});

final accountsListProvider = FutureProvider<List<BankAccount>>((ref) async {
  final repo = ref.watch(accountsRepositoryProvider);
  return repo.fetchAccounts();
});

final totalBalanceInrProvider = Provider<double>((ref) {
  final accounts = ref.watch(accountsListProvider).asData?.value ?? const [];
  return accounts.fold<double>(0, (sum, item) => sum + item.balanceInr);
});

class AccountMutationsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> addAccount(BankAccount account) async {
    state = const AsyncLoading();
    try {
      await ref.read(accountsRepositoryProvider).createAccount(account);
      ref.invalidate(accountsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> makePrimary(String accountId) async {
    state = const AsyncLoading();
    try {
      await ref.read(accountsRepositoryProvider).setPrimaryAccount(accountId);
      ref.invalidate(accountsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

final accountMutationsProvider =
    NotifierProvider<AccountMutationsNotifier, AsyncValue<void>>(
  AccountMutationsNotifier.new,
);
