import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class BillsScreen extends ConsumerStatefulWidget {
  const BillsScreen({super.key});

  @override
  ConsumerState<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends ConsumerState<BillsScreen> {
  String _filter = 'All';

  static const List<String> _filters = ['All', 'Due', 'AutoPay', 'Paid'];

  final List<_BillItem> _bills = [
    _BillItem(
      title: 'BESCOM Electricity',
      provider: 'Consumer •••• 8841',
      dueLabel: 'Due in 2 days',
      amount: 1620,
      autoPay: true,
      isPaid: false,
      isUrgent: true,
      icon: Icons.bolt_rounded,
      accent: Color(0xFFD97706),
    ),
    _BillItem(
      title: 'RuPay Card Statement',
      provider: 'HDFC •••• 3088',
      dueLabel: 'Due 12 Jan',
      amount: 14680,
      autoPay: false,
      isPaid: false,
      isUrgent: false,
      icon: Icons.credit_card_rounded,
      accent: FinoraColors.purple,
    ),
    _BillItem(
      title: 'Airtel Xstream Fiber',
      provider: 'Broadband AutoPay',
      dueLabel: 'Due 05 Jan',
      amount: 999,
      autoPay: true,
      isPaid: false,
      isUrgent: false,
      icon: Icons.wifi_rounded,
      accent: FinoraColors.navy,
    ),
    _BillItem(
      title: 'Society Maintenance',
      provider: 'Noida RWA • UPI',
      dueLabel: 'Paid on 10 Dec',
      amount: 3200,
      autoPay: false,
      isPaid: true,
      isUrgent: false,
      icon: Icons.apartment_rounded,
      accent: Color(0xFF059669),
    ),
  ];

  String _formatInr(int amount) {
    final s = amount.toString();
    if (s.length <= 3) return '₹$s';
    final lastThree = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{2})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree';
  }

  void _markPaid(int index) {
    final current = _bills[index];
    if (current.isPaid) return;
    setState(() {
      _bills[index] = current.copyWith(
        isPaid: true,
        isUrgent: false,
        dueLabel: 'Paid today',
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${current.title} marked as paid.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pendingTotal = _bills
        .where((b) => !b.isPaid)
        .fold<int>(0, (sum, b) => sum + b.amount);
    final pendingCount = _bills.where((b) => !b.isPaid).length;

    final visibleBills = _bills.where((b) {
      if (_filter == 'Due') return !b.isPaid;
      if (_filter == 'AutoPay') return b.autoPay;
      if (_filter == 'Paid') return b.isPaid;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: FinoraColors.lightBackground,
      appBar: AppBar(
        backgroundColor: FinoraColors.lightBackground,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Bills & AutoPay'),
        actions: [
          IconButton(
            onPressed: () => context.go('/add'),
            tooltip: 'Record Payment',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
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
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upcoming Bills Payable',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatInr(pendingTotal),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$pendingCount bills pending this cycle • INR reminders active',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final f = _filters[index];
                final selected = _filter == f;
                return ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                  labelStyle: TextStyle(
                    color: selected ? FinoraColors.purple : FinoraColors.navy,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  onSelected: (_) => setState(() => _filter = f),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          ...visibleBills.map((bill) {
            final actualIndex = _bills.indexOf(bill);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: bill.isUrgent && !bill.isPaid
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.6)
                      : FinoraColors.navy.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: bill.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(bill.icon, color: bill.accent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bill.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: FinoraColors.navy,
                              ),
                            ),
                            Text(
                              '${bill.provider} • ${bill.dueLabel}',
                              style: TextStyle(
                                fontSize: 12,
                                color: bill.isUrgent && !bill.isPaid
                                    ? const Color(0xFFB45309)
                                    : FinoraColors.navy.withValues(alpha: 0.62),
                                fontWeight: bill.isUrgent && !bill.isPaid
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _formatInr(bill.amount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: FinoraColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Text(
                        'AutoPay',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: FinoraColors.navy,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Switch.adaptive(
                        activeTrackColor: FinoraColors.purple,
                        value: bill.autoPay,
                        onChanged: (v) {
                          setState(() {
                            _bills[actualIndex] = bill.copyWith(autoPay: v);
                          });
                        },
                      ),
                      const Spacer(),
                      if (bill.isPaid)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Paid',
                            style: TextStyle(
                              color: Color(0xFF065F46),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        FilledButton.tonal(
                          onPressed: () => _markPaid(actualIndex),
                          child: const Text('Mark Paid'),
                        ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _BillItem {
  final String title;
  final String provider;
  final String dueLabel;
  final int amount;
  final bool autoPay;
  final bool isPaid;
  final bool isUrgent;
  final IconData icon;
  final Color accent;

  const _BillItem({
    required this.title,
    required this.provider,
    required this.dueLabel,
    required this.amount,
    required this.autoPay,
    required this.isPaid,
    required this.isUrgent,
    required this.icon,
    required this.accent,
  });

  _BillItem copyWith({
    String? dueLabel,
    bool? autoPay,
    bool? isPaid,
    bool? isUrgent,
  }) {
    return _BillItem(
      title: title,
      provider: provider,
      dueLabel: dueLabel ?? this.dueLabel,
      amount: amount,
      autoPay: autoPay ?? this.autoPay,
      isPaid: isPaid ?? this.isPaid,
      isUrgent: isUrgent ?? this.isUrgent,
      icon: icon,
      accent: accent,
    );
  }
}
