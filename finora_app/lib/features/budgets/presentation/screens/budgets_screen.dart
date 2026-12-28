import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  final List<_BudgetCategory> _budgets = [
    _BudgetCategory(
      name: 'Food & Dining',
      spent: 8450,
      limit: 10000,
      icon: Icons.fastfood_rounded,
      accent: FinoraColors.purple,
    ),
    _BudgetCategory(
      name: 'Bills & Utilities',
      spent: 4620,
      limit: 5000,
      icon: Icons.bolt_rounded,
      accent: Color(0xFFD97706),
    ),
    _BudgetCategory(
      name: 'Rent & Housing',
      spent: 18000,
      limit: 18000,
      icon: Icons.home_rounded,
      accent: FinoraColors.navy,
    ),
    _BudgetCategory(
      name: 'Shopping',
      spent: 5375,
      limit: 6000,
      icon: Icons.shopping_bag_rounded,
      accent: Color(0xFF0F766E),
    ),
    _BudgetCategory(
      name: 'Travel & Metro',
      spent: 2150,
      limit: 3500,
      icon: Icons.directions_subway_rounded,
      accent: Color(0xFF2563EB),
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

  Future<void> _editLimit(int index) async {
    final item = _budgets[index];
    final controller = TextEditingController(text: item.limit.toString());
    final formKey = GlobalKey<FormState>();

    final newLimit = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Edit ${item.name} Limit',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: FinoraColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Current spend: ${_formatInr(item.spent)}',
                style: TextStyle(
                  color: FinoraColors.navy.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Monthly Limit (INR)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (val) {
                  final parsed = int.tryParse((val ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid limit greater than ₹0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: FinoraColors.purple,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    Navigator.of(ctx).pop(int.parse(controller.text.trim()));
                  },
                  child: const Text(
                    'Save Limit',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (newLimit != null && mounted) {
      setState(() {
        _budgets[index] = item.copyWith(limit: newLimit);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.name} limit updated to ${_formatInr(newLimit)}.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalSpent = _budgets.fold<int>(0, (sum, e) => sum + e.spent);
    final totalLimit = _budgets.fold<int>(0, (sum, e) => sum + e.limit);
    final ratio = totalLimit == 0 ? 0.0 : (totalSpent / totalLimit).clamp(0.0, 1.0);
    final remaining = totalLimit - totalSpent;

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
        title: const Text('Monthly Budgets'),
        actions: [
          IconButton(
            onPressed: () => context.push('/reports'),
            tooltip: 'Reports',
            icon: const Icon(Icons.insights_rounded),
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
                Row(
                  children: [
                    Text(
                      'December 2026 Budget',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${(ratio * 100).round()}% used',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${_formatInr(totalSpent)} / ${_formatInr(totalLimit)}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 10,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF34D399),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  remaining >= 0
                      ? '${_formatInr(remaining)} remaining across 5 categories'
                      : '${_formatInr(remaining.abs())} over monthly budget',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Category Limits',
            style: theme.textTheme.titleMedium?.copyWith(
              color: FinoraColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(_budgets.length, (index) {
            final item = _budgets[index];
            final pct = item.limit == 0
                ? 0.0
                : (item.spent / item.limit).clamp(0.0, 1.0);
            final isNearLimit = item.spent >= (item.limit * 0.9);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isNearLimit
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                      : FinoraColors.navy.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: item.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.icon, color: item.accent, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: FinoraColors.navy,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              '${_formatInr(item.spent)} of ${_formatInr(item.limit)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: FinoraColors.navy.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _editLimit(index),
                        tooltip: 'Edit limit',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: FinoraColors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 8,
                      backgroundColor: FinoraColors.navy.withValues(alpha: 0.09),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isNearLimit ? const Color(0xFFD97706) : item.accent,
                      ),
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

class _BudgetCategory {
  final String name;
  final int spent;
  final int limit;
  final IconData icon;
  final Color accent;

  const _BudgetCategory({
    required this.name,
    required this.spent,
    required this.limit,
    required this.icon,
    required this.accent,
  });

  _BudgetCategory copyWith({int? limit}) {
    return _BudgetCategory(
      name: name,
      spent: spent,
      limit: limit ?? this.limit,
      icon: icon,
      accent: accent,
    );
  }
}
