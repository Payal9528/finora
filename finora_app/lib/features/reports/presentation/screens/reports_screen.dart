import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  int _periodIndex = 0;

  static const List<_ReportPeriod> _periods = [
    _ReportPeriod(
      label: 'This Month',
      inflow: 84500,
      outflow: 36445,
      upiShare: 0.56,
      categories: [
        _CategorySlice('Rent & Housing', 18000, FinoraColors.navy),
        _CategorySlice('Food & Dining', 8450, FinoraColors.purple),
        _CategorySlice('Shopping', 5375, Color(0xFF0F766E)),
        _CategorySlice('Bills & Utilities', 4620, Color(0xFFD97706)),
      ],
    ),
    _ReportPeriod(
      label: 'Last 3M',
      inflow: 253500,
      outflow: 118900,
      upiShare: 0.61,
      categories: [
        _CategorySlice('Rent & Housing', 54000, FinoraColors.navy),
        _CategorySlice('Food & Dining', 27800, FinoraColors.purple),
        _CategorySlice('Shopping', 21100, Color(0xFF0F766E)),
        _CategorySlice('Bills & Utilities', 16000, Color(0xFFD97706)),
      ],
    ),
    _ReportPeriod(
      label: 'FY 26-27',
      inflow: 760500,
      outflow: 342100,
      upiShare: 0.59,
      categories: [
        _CategorySlice('Rent & Housing', 162000, FinoraColors.navy),
        _CategorySlice('Food & Dining', 76400, FinoraColors.purple),
        _CategorySlice('Shopping', 58700, Color(0xFF0F766E)),
        _CategorySlice('Bills & Utilities', 45000, Color(0xFFD97706)),
      ],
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final period = _periods[_periodIndex];
    final net = period.inflow - period.outflow;
    final savingsRate = period.inflow == 0
        ? 0
        : ((net / period.inflow) * 100).clamp(0, 100).round();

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
        title: const Text('Reports & Insights'),
        actions: [
          IconButton(
            onPressed: () => context.push('/ai-assistant'),
            tooltip: 'Ask Co-Pilot',
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Wrap(
            spacing: 8,
            children: List.generate(_periods.length, (i) {
              final selected = _periodIndex == i;
              return ChoiceChip(
                label: Text(_periods[i].label),
                selected: selected,
                selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                labelStyle: TextStyle(
                  color: selected ? FinoraColors.purple : FinoraColors.navy,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                onSelected: (_) => setState(() => _periodIndex = i),
              );
            }),
          ),
          const SizedBox(height: 16),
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
                  'Net Surplus (${period.label})',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatInr(net),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Inflow',
                        value: _formatInr(period.inflow),
                        color: const Color(0xFF34D399),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Outflow',
                        value: _formatInr(period.outflow),
                        color: const Color(0xFFFCA5A5),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Savings',
                        value: '$savingsRate%',
                        color: const Color(0xFFFBBF24),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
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
                Text(
                  'Payment Rail Mix',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: FinoraColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 12,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (period.upiShare * 100).round(),
                          child: Container(color: FinoraColors.purple),
                        ),
                        Expanded(
                          flex: ((1 - period.upiShare) * 100).round(),
                          child: Container(color: FinoraColors.navy),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'UPI: ${(period.upiShare * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: FinoraColors.purple,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Cards & NetBanking: ${((1 - period.upiShare) * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: FinoraColors.navy,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Spend by Category',
            style: theme.textTheme.titleMedium?.copyWith(
              color: FinoraColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...period.categories.map((slice) {
            final pct = period.outflow == 0
                ? 0.0
                : (slice.amount / period.outflow).clamp(0.0, 1.0);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: FinoraColors.navy.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: slice.color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          slice.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: FinoraColors.navy,
                          ),
                        ),
                      ),
                      Text(
                        '${_formatInr(slice.amount)} (${(pct * 100).round()}%)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: FinoraColors.navy,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 7,
                      backgroundColor: FinoraColors.navy.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(slice.color),
                    ),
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

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySlice {
  final String name;
  final int amount;
  final Color color;

  const _CategorySlice(this.name, this.amount, this.color);
}

class _ReportPeriod {
  final String label;
  final int inflow;
  final int outflow;
  final double upiShare;
  final List<_CategorySlice> categories;

  const _ReportPeriod({
    required this.label,
    required this.inflow,
    required this.outflow,
    required this.upiShare,
    required this.categories,
  });
}
