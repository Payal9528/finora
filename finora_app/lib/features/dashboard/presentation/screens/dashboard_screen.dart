import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _hideBalance = false;

  static const List<_LedgerItem> _recentTxns = [
    _LedgerItem(
      title: 'Swiggy • UPI',
      subtitle: 'HDFC UPI • Today, 1:15 PM',
      amount: '-₹485',
      isDebit: true,
      icon: Icons.fastfood_rounded,
    ),
    _LedgerItem(
      title: 'Salary Credit',
      subtitle: 'ICICI Bank • 25 Dec',
      amount: '+₹84,500',
      isDebit: false,
      icon: Icons.account_balance_rounded,
    ),
    _LedgerItem(
      title: 'BESCOM Electricity Bill',
      subtitle: 'AutoPay • 23 Dec',
      amount: '-₹1,620',
      isDebit: true,
      icon: Icons.bolt_rounded,
    ),
    _LedgerItem(
      title: 'DMart Grocery',
      subtitle: 'RuPay Credit • 21 Dec',
      amount: '-₹2,340',
      isDebit: true,
      icon: Icons.shopping_bag_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: FinoraColors.lightBackground,
      appBar: AppBar(
        backgroundColor: FinoraColors.lightBackground,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Namaste, Aarav',
              style: theme.textTheme.titleMedium?.copyWith(
                color: FinoraColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Personal Mode • INR Ledger',
              style: theme.textTheme.labelSmall?.copyWith(
                color: FinoraColors.navy.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/ai-assistant'),
            tooltip: 'AI Assistant',
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
          IconButton(
            onPressed: () => context.push('/notifications'),
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future<void>.delayed(const Duration(milliseconds: 450));
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    FinoraColors.navy,
                    Color(0xFF23184E),
                    FinoraColors.purple,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: FinoraColors.navy.withValues(alpha: 0.22),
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
                      Text(
                        'Total Available Balance',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            setState(() => _hideBalance = !_hideBalance),
                        icon: Icon(
                          _hideBalance
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _hideBalance ? '₹ ••••••' : '₹1,48,920.00',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _CashflowPill(
                          label: 'Monthly Inflow',
                          value: _hideBalance ? '₹ ••••' : '+₹84,500',
                          color: const Color(0xFF34D399),
                          icon: Icons.south_west_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _CashflowPill(
                          label: 'Monthly Spend',
                          value: _hideBalance ? '₹ ••••' : '-₹36,445',
                          color: const Color(0xFFFCA5A5),
                          icon: Icons.north_east_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuickAction(
                  label: 'Record UPI',
                  icon: Icons.qr_code_scanner_rounded,
                  onTap: () => context.go('/add'),
                ),
                _QuickAction(
                  label: 'Accounts',
                  icon: Icons.account_balance_wallet_rounded,
                  onTap: () => context.push('/accounts'),
                ),
                _QuickAction(
                  label: 'Bills',
                  icon: Icons.receipt_long_rounded,
                  onTap: () => context.push('/bills'),
                ),
                _QuickAction(
                  label: 'Budgets',
                  icon: Icons.pie_chart_rounded,
                  onTap: () => context.push('/budgets'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: FinoraColors.navy.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Monthly Budget Pulse',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: FinoraColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '72% used',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: FinoraColors.purple,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: 0.72,
                      minHeight: 9,
                      backgroundColor: FinoraColors.navy.withValues(alpha: 0.1),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        FinoraColors.purple,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '₹36,445 spent of ₹50,600 target • ₹14,155 remaining',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FinoraColors.navy.withValues(alpha: 0.68),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Text(
                  'Recent Activity',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: FinoraColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => context.go('/transactions'),
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ..._recentTxns.map(
              (item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: FinoraColors.navy.withValues(alpha: 0.07),
                  ),
                ),
                child: ListTile(
                  onTap: () => context.push('/transaction-details'),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: (item.isDebit
                              ? FinoraColors.navy
                              : const Color(0xFF059669))
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      item.icon,
                      size: 20,
                      color: item.isDebit
                          ? FinoraColors.navy
                          : const Color(0xFF059669),
                    ),
                  ),
                  title: Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: FinoraColors.navy,
                    ),
                  ),
                  subtitle: Text(
                    item.subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: FinoraColors.navy.withValues(alpha: 0.62),
                    ),
                  ),
                  trailing: Text(
                    item.amount,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: item.isDebit
                          ? FinoraColors.navy
                          : const Color(0xFF059669),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashflowPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _CashflowPill({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: FinoraColors.navy.withValues(alpha: 0.09),
                ),
              ),
              child: const Icon(
                Icons.circle,
                size: 0,
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -35),
              child: Icon(
                icon,
                color: FinoraColors.purple,
                size: 24,
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -14),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: FinoraColors.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedgerItem {
  final String title;
  final String subtitle;
  final String amount;
  final bool isDebit;
  final IconData icon;

  const _LedgerItem({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isDebit,
    required this.icon,
  });
}
