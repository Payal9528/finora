import 'package:finora/features/accounts/data/accounts_repository.dart';
import 'package:finora/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:finora/features/transactions/data/transactions_repository.dart';
import 'package:finora/features/transactions/presentation/providers/transactions_providers.dart';
import 'package:finora/features/transactions/presentation/widgets/add_transaction_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTransactionMutationsNotifier extends TransactionMutationsNotifier {
  int addCalls = 0;

  @override
  Future<bool> addTransaction(LedgerTransaction tx) async {
    addCalls += 1;
    state = const AsyncData(null);
    return true;
  }
}

void main() {
  testWidgets(
    'AddTransactionSheet save triggers transactionsListProvider and accountsListProvider refresh',
    (tester) async {
      var txBuilds = 0;
      var accountsBuilds = 0;
      final fakeMutations = _FakeTransactionMutationsNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            transactionsListProvider.overrideWith((ref) async {
              txBuilds += 1;
              return const <LedgerTransaction>[];
            }),
            accountsListProvider.overrideWith((ref) async {
              accountsBuilds += 1;
              return const <BankAccount>[];
            }),
            transactionMutationsProvider.overrideWith(() => fakeMutations),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                ref.watch(transactionsListProvider);
                ref.watch(accountsListProvider);

                return Scaffold(
                  body: Builder(
                    builder: (innerContext) => ElevatedButton(
                      onPressed: () async {
                        final saved = await showModalBottomSheet<bool>(
                          context: innerContext,
                          builder: (_) => const AddTransactionSheet(),
                        );
                        if (saved == true) {
                          ref.invalidate(transactionsListProvider);
                          ref.invalidate(accountsListProvider);
                        }
                      },
                      child: const Text('Open Sheet'),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(txBuilds, 1);
      expect(accountsBuilds, 1);

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Merchant / Title'),
        'Swiggy Order',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount (INR)'),
        '450',
      );

      await tester.tap(find.text('Save & Refresh Ledger'));
      await tester.pumpAndSettle();

      expect(fakeMutations.addCalls, 1);
      expect(txBuilds, greaterThanOrEqualTo(2));
      expect(accountsBuilds, greaterThanOrEqualTo(2));
    },
  );
}