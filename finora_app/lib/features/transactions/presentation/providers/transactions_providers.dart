import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../accounts/presentation/providers/accounts_providers.dart';
import '../../data/transactions_repository.dart';

class TransactionsFilterNotifier extends Notifier<TransactionsFilter> {
  @override
  TransactionsFilter build() => const TransactionsFilter();

  void setFilter(TransactionsFilter filter) => state = filter;

  void updateEntryType(String? entryType) {
    state = TransactionsFilter(
      entryType: entryType,
      paymentRail: state.paymentRail,
      accountId: state.accountId,
      search: state.search,
    );
  }

  void updatePaymentRail(String? paymentRail) {
    state = TransactionsFilter(
      entryType: state.entryType,
      paymentRail: paymentRail,
      accountId: state.accountId,
      search: state.search,
    );
  }

  void updateAccountId(String? accountId) {
    state = TransactionsFilter(
      entryType: state.entryType,
      paymentRail: state.paymentRail,
      accountId: accountId,
      search: state.search,
    );
  }

  void updateSearch(String search) {
    state = TransactionsFilter(
      entryType: state.entryType,
      paymentRail: state.paymentRail,
      accountId: state.accountId,
      search: search,
    );
  }

  void reset() => state = const TransactionsFilter();
}

final transactionsFilterProvider =
    NotifierProvider<TransactionsFilterNotifier, TransactionsFilter>(
  TransactionsFilterNotifier.new,
);

final transactionsRepositoryProvider = Provider<TransactionsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TransactionsRepository(apiClient);
});

final transactionsListProvider =
    FutureProvider<List<LedgerTransaction>>((ref) async {
  final repo = ref.watch(transactionsRepositoryProvider);
  return repo.fetchTransactions();
});

final filteredTransactionsListProvider =
    Provider<AsyncValue<List<LedgerTransaction>>>((ref) {
  final rawAsync = ref.watch(transactionsListProvider);
  final filter = ref.watch(transactionsFilterProvider);

  return rawAsync.whenData((items) {
    final normalizedType = filter.entryType?.trim().toUpperCase();
    final normalizedRail = filter.paymentRail?.trim().toUpperCase();
    final normalizedAccount = filter.accountId?.trim() ?? '';
    final query = filter.search.trim().toLowerCase();

    return items.where((tx) {
      if (normalizedType != null &&
          normalizedType.isNotEmpty &&
          normalizedType != 'ALL' &&
          tx.entryType.trim().toUpperCase() != normalizedType) {
        return false;
      }

      if (normalizedRail != null &&
          normalizedRail.isNotEmpty &&
          normalizedRail != 'ALL' &&
          tx.paymentRail.trim().toUpperCase() != normalizedRail) {
        return false;
      }

      if (normalizedAccount.isNotEmpty &&
          tx.accountId.trim() != normalizedAccount) {
        return false;
      }

      if (query.isNotEmpty) {
        final haystack = [
          tx.title,
          tx.category,
          tx.paymentRail,
          tx.entryType,
          tx.utrRef,
          tx.notes,
          tx.amountInr.toStringAsFixed(2),
        ].join(' ').toLowerCase();

        if (!haystack.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList(growable: false);
  });
});

final monthlyOutflowInrProvider = Provider<double>((ref) {
  final items =
      ref.watch(filteredTransactionsListProvider).asData?.value ?? const [];
  return items
      .where((tx) => !tx.isCredit)
      .fold<double>(0, (sum, tx) => sum + tx.amountInr);
});

class TransactionMutationsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> addTransaction(LedgerTransaction tx) async {
    state = const AsyncLoading();
    try {
      await ref.read(transactionsRepositoryProvider).createTransaction(tx);
      ref.invalidate(transactionsListProvider);
      ref.invalidate(accountsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> removeTransaction(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(transactionsRepositoryProvider).deleteTransaction(id);
      ref.invalidate(transactionsListProvider);
      ref.invalidate(accountsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

final transactionMutationsProvider =
    NotifierProvider<TransactionMutationsNotifier, AsyncValue<void>>(
  TransactionMutationsNotifier.new,
);