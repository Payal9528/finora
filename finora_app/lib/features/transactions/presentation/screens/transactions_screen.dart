import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/transactions_repository.dart';
import '../providers/transactions_providers.dart';
import '../../../accounts/presentation/providers/accounts_providers.dart';
import '../widgets/add_transaction_sheet.dart';

String _formatInr(double value) {
  final isNegative = value < 0;
  final fixed = value.abs().toStringAsFixed(0);
  if (fixed.length <= 3) {
    return '${isNegative ? '-' : ''}â‚¹$fixed';
  }
  final lastThree = fixed.substring(fixed.length - 3);
  final rest = fixed.substring(0, fixed.length - 3);
  final groupedRest = rest.replaceAllMapped(
    RegExp(r'\B(?=(\d{2})+(?!\d))'),
    (m) => ',',
  );
  return '${isNegative ? '-' : ''}â‚¹$groupedRest,$lastThree';
}

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateFilter({
    String? entryType,
    bool clearEntryType = false,
    String? paymentRail,
    bool clearPaymentRail = false,
    String? search,
  }) {
    final current = ref.read(transactionsFilterProvider);
    ref.read(transactionsFilterProvider.notifier).setFilter(
          TransactionsFilter(
            entryType: clearEntryType ? null : (entryType ?? current.entryType),
            paymentRail:
                clearPaymentRail ? null : (paymentRail ?? current.paymentRail),
            accountId: current.accountId,
            search: search ?? current.search,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(transactionsFilterProvider);
    final asyncTx = ref.watch(transactionsListProvider);
    final monthlyOutflow = ref.watch(monthlyOutflowInrProvider);
    final mutationState = ref.watch(transactionMutationsProvider);

    ref.listen<AsyncValue<void>>(transactionMutationsProvider, (prev, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error.toString())),
        );
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          'UPI & Ledger',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(transactionsListProvider),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh ledger',
          ),
        ],
      ),
            floatingActionButton: FloatingActionButton.extended(
        heroTag: 'transactions_add_entry_fab',
        backgroundColor: const Color(0xFF23184E),
        foregroundColor: Colors.white,
        onPressed: _openAddTransactionSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Entry',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body:RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(transactionsListProvider);
          await ref.read(transactionsListProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _LedgerHeroCard(
              monthlyOutflowInr: monthlyOutflow,
              activeRail: filter.paymentRail,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              onChanged: (value) => _updateFilter(search: value),
              decoration: InputDecoration(
                hintText: 'Search merchant, category, or UTR...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: filter.search.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          _updateFilter(search: '');
                        },
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE7E9F2)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE7E9F2)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterPill(
                    label: 'All',
                    selected: filter.entryType == null && filter.paymentRail == null,
                    onTap: () {
                      ref.read(transactionsFilterProvider.notifier).setFilter(
                            TransactionsFilter(search: filter.search),
                          );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Debits',
                    selected: filter.entryType == 'DEBIT',
                    onTap: () => _updateFilter(entryType: 'DEBIT'),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Credits',
                    selected: filter.entryType == 'CREDIT',
                    onTap: () => _updateFilter(entryType: 'CREDIT'),
                  ),
                  const SizedBox(width: 8),
                  for (final rail in const ['UPI', 'RUPAY', 'NEFT', 'CASH']) ...[
                    _FilterPill(
                      label: rail,
                      selected: filter.paymentRail == rail,
                      onTap: () => _updateFilter(
                        paymentRail: filter.paymentRail == rail ? null : rail,
                        clearPaymentRail: filter.paymentRail == rail,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            asyncTx.when(
              loading: () => const _LedgerSkeleton(),
              error: (err, _) => _LedgerErrorCard(
                message: err.toString(),
                onRetry: () => ref.invalidate(transactionsListProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const _LedgerEmptyCard();
                }
                return Column(
                  children: [
                    for (final tx in items) ...[
                      _LedgerTileCard(
                        tx: tx,
                        busy: mutationState.isLoading,
                        onDelete: () async {
                          final ok = await ref
                              .read(transactionMutationsProvider.notifier)
                              .removeTransaction(tx.id);
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${tx.title} removed from ledger.'),
                              ),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddTransactionSheet() async {
    final result = await showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddTransactionSheet(),
    );

    if (!mounted || result == null) return;

    if (result is LedgerTransaction) {
      final ok = await ref
          .read(transactionMutationsProvider.notifier)
          .addTransaction(result);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Ledger entry saved & synced.'
                : 'Could not save transaction.',
          ),
        ),
      );
      return;
    }

    if (result == true) {
      ref.invalidate(transactionsListProvider);
      ref.invalidate(accountsListProvider);
      await ref.read(transactionsListProvider.future);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ledger refreshed.')),
      );
    }
  }
}

class _LedgerHeroCard extends StatelessWidget {
  const _LedgerHeroCard({
    required this.monthlyOutflowInr,
    required this.activeRail,
  });

  final double monthlyOutflowInr;
  final String? activeRail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F1736),
            Color(0xFF23184E),
            Color(0xFF6D28D9),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF23184E).withValues(alpha: 0.25),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Filtered Outflow',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatInr(monthlyOutflowInr),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              activeRail ?? 'ALL RAILS',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: const Color(0xFF23184E),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF141829),
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      backgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFE7E9F2)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }
}

class _LedgerTileCard extends StatelessWidget {
  const _LedgerTileCard({
    required this.tx,
    required this.busy,
    required this.onDelete,
  });

  final LedgerTransaction tx;
  final bool busy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final credit = tx.isCredit;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7E9F2)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: credit
                  ? const Color(0xFFE8F8EF)
                  : const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              credit ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: credit
                  ? const Color(0xFF15803D)
                  : const Color(0xFF6D28D9),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF141829),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.utrRef.isNotEmpty
                      ? '${tx.paymentRail} â€¢ UTR ${tx.utrRef}'
                      : '${tx.paymentRail} â€¢ ${tx.category}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF646C85),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${credit ? '+' : '-'}${_formatInr(tx.amountInr)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: credit
                      ? const Color(0xFF15803D)
                      : const Color(0xFF141829),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (!busy)
                GestureDetector(
                  onTap: onDelete,
                  child: const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Delete',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFB91C1C),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LedgerSkeleton extends StatelessWidget {
  const _LedgerSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        4,
        (i) => Container(
          height: 74,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class _LedgerEmptyCard extends StatelessWidget {
  const _LedgerEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_rounded, size: 34, color: Color(0xFF6D28D9)),
          SizedBox(height: 8),
          Text(
            'No matching transactions',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          SizedBox(height: 4),
          Text(
            'Try clearing your search or UPI rail filter.',
            style: TextStyle(color: Color(0xFF646C85), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _LedgerErrorCard extends StatelessWidget {
  const _LedgerErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFB91C1C)),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
