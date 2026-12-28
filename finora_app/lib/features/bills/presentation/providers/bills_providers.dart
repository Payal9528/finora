import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../data/bills_repository.dart';

final billsRepositoryProvider = Provider<BillsRepository>((ref) {
  return BillsRepository(ref.watch(apiClientProvider));
});

final billsListProvider =
    FutureProvider.autoDispose<List<RecurringBill>>((ref) {
  return ref.watch(billsRepositoryProvider).fetchBills();
});

final upcomingBillsTotalInrProvider = Provider.autoDispose<double>((ref) {
  final asyncBills = ref.watch(billsListProvider);
  return asyncBills.maybeWhen(
    data: (items) => items
        .where((b) => !b.isPaid)
        .fold<double>(0, (sum, b) => sum + b.amountInr),
    orElse: () => 0,
  );
});

class BillMutationsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> addBill(RecurringBill bill) async {
    state = const AsyncLoading();
    try {
      await ref.read(billsRepositoryProvider).createBill(bill);
      ref.invalidate(billsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> toggleAutoPay({
    required String billId,
    required bool enabled,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(billsRepositoryProvider)
          .toggleAutoPay(billId: billId, enabled: enabled);
      ref.invalidate(billsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> markPaid(String billId) async {
    state = const AsyncLoading();
    try {
      await ref.read(billsRepositoryProvider).markPaid(billId);
      ref.invalidate(billsListProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }
}

final billMutationsProvider =
    NotifierProvider<BillMutationsNotifier, AsyncValue<void>>(
  BillMutationsNotifier.new,
);
