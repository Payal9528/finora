import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/accounts_repository.dart';
import '../providers/accounts_providers.dart';

String _formatInr(double value) {
  final isNegative = value < 0;
  final fixed = value.abs().toStringAsFixed(0);
  if (fixed.length <= 3) {
    return '${isNegative ? '-' : ''}₹$fixed';
  }
  final lastThree = fixed.substring(fixed.length - 3);
  final rest = fixed.substring(0, fixed.length - 3);
  final groupedRest = rest.replaceAllMapped(
    RegExp(r'\B(?=(\d{2})+(?!\d))'),
    (m) => ',',
  );
  return '${isNegative ? '-' : ''}₹$groupedRest,$lastThree';
}

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncAccounts = ref.watch(accountsListProvider);
    final totalBalance = ref.watch(totalBalanceInrProvider);
    final mutationState = ref.watch(accountMutationsProvider);

    ref.listen<AsyncValue<void>>(accountMutationsProvider, (prev, next) {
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
          'Accounts & UPI',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(accountsListProvider),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh accounts',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(accountsListProvider);
          await ref.read(accountsListProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _AccountsHeroCard(
              totalBalanceInr: totalBalance,
              accountsAsync: asyncAccounts,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Text(
                  'Linked Bank Accounts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF141829),
                  ),
                ),
                const Spacer(),
                if (mutationState.isLoading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            asyncAccounts.when(
              loading: () => const _AccountsSkeleton(),
              error: (err, _) => _AccountsErrorCard(
                message: err.toString(),
                onRetry: () => ref.invalidate(accountsListProvider),
              ),
              data: (accounts) {
                if (accounts.isEmpty) {
                  return const _AccountsEmptyCard();
                }
                return Column(
                  children: [
                    for (final account in accounts) ...[
                      _AccountCard(
                        account: account,
                        busy: mutationState.isLoading,
                        onMakePrimary: account.isPrimary
                            ? null
                            : () async {
                                final ok = await ref
                                    .read(accountMutationsProvider.notifier)
                                    .makePrimary(account.id);
                                if (ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${account.bankName} set as primary.',
                                      ),
                                    ),
                                  );
                                }
                              },
                      ),
                      const SizedBox(height: 12),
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
}

class _AccountsHeroCard extends StatelessWidget {
  const _AccountsHeroCard({
    required this.totalBalanceInr,
    required this.accountsAsync,
  });

  final double totalBalanceInr;
  final AsyncValue<List<BankAccount>> accountsAsync;

  @override
  Widget build(BuildContext context) {
    final count = accountsAsync.maybeWhen(
      data: (items) => items.length,
      orElse: () => 0,
    );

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
            Color(0xFF5B21B6),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF23184E).withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Color(0xFFC4B5FD),
                      size: 15,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Consolidated INR',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '$count linked',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Total Balance',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatInr(totalBalanceInr),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.busy,
    required this.onMakePrimary,
  });

  final BankAccount account;
  final bool busy;
  final VoidCallback? onMakePrimary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: account.isPrimary
              ? const Color(0xFF5B21B6)
              : const Color(0xFFE7E9F2),
          width: account.isPrimary ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EEFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Color(0xFF5B21B6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            account.bankName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF141829),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (account.isPrimary) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FE),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'PRIMARY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF5B21B6),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${account.accountType} • ${account.maskedNumber}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF646C85),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _formatInr(account.balanceInr),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF141829),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (account.ifsc.isNotEmpty || account.upiId.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (account.upiId.isNotEmpty)
                  _MetaChip(icon: Icons.alternate_email_rounded, label: account.upiId),
                if (account.ifsc.isNotEmpty)
                  _MetaChip(icon: Icons.qr_code_2_rounded, label: 'IFSC ${account.ifsc}'),
              ],
            ),
          ],
          if (onMakePrimary != null) ...[
            const Divider(height: 20, color: Color(0xFFF0F1F6)),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                onPressed: busy ? null : onMakePrimary,
                child: const Text('Set as Primary'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE7E9F2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF4F46E5)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountsSkeleton extends StatelessWidget {
  const _AccountsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (i) => Container(
          height: 108,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}

class _AccountsEmptyCard extends StatelessWidget {
  const _AccountsEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        children: [
          Icon(Icons.account_balance_outlined, size: 36, color: Color(0xFF5B21B6)),
          SizedBox(height: 10),
          Text(
            'No bank accounts linked',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          SizedBox(height: 4),
          Text(
            'Add a savings account, RuPay card, or UPI wallet to track balances.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF646C85), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _AccountsErrorCard extends StatelessWidget {
  const _AccountsErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
