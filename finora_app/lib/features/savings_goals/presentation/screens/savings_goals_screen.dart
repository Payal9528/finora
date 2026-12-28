import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class SavingsGoalsScreen extends ConsumerStatefulWidget {
  const SavingsGoalsScreen({super.key});

  @override
  ConsumerState<SavingsGoalsScreen> createState() => _SavingsGoalsScreenState();
}

class _SavingsGoalsScreenState extends ConsumerState<SavingsGoalsScreen> {
  final List<_SavingsGoal> _goals = [
    _SavingsGoal(
      title: 'Emergency Fund (6M)',
      saved: 165000,
      target: 240000,
      eta: 'Target: Aug 2027',
      icon: Icons.shield_rounded,
      accent: Color(0xFF059669),
    ),
    _SavingsGoal(
      title: 'Family Trip • Udaipur',
      saved: 38000,
      target: 60000,
      eta: 'Target: Mar 2027',
      icon: Icons.flight_takeoff_rounded,
      accent: FinoraColors.purple,
    ),
    _SavingsGoal(
      title: 'Workstation Upgrade',
      saved: 52000,
      target: 95000,
      eta: 'Target: Jun 2027',
      icon: Icons.laptop_mac_rounded,
      accent: FinoraColors.navy,
    ),
    _SavingsGoal(
      title: 'Tax & PPF Buffer',
      saved: 45000,
      target: 50000,
      eta: 'Target: Feb 2027',
      icon: Icons.account_balance_rounded,
      accent: Color(0xFFD97706),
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

  Future<void> _addFunds(int index) async {
    final goal = _goals[index];
    final controller = TextEditingController(text: '2000');
    final formKey = GlobalKey<FormState>();

    final added = await showModalBottomSheet<int>(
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
                'Add to ${goal.title}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: FinoraColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Saved ${_formatInr(goal.saved)} of ${_formatInr(goal.target)}',
                style: TextStyle(
                  color: FinoraColors.navy.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [500, 2000, 5000].map((amt) {
                  return ActionChip(
                    label: Text('+₹$amt'),
                    onPressed: () => controller.text = amt.toString(),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Deposit Amount (INR)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (val) {
                  final parsed = int.tryParse((val ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter an amount greater than ₹0';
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
                    'Allocate Funds',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (added != null && mounted) {
      setState(() {
        _goals[index] = goal.copyWith(saved: goal.saved + added);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added ${_formatInr(added)} to ${goal.title}.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalSaved = _goals.fold<int>(0, (sum, g) => sum + g.saved);
    final totalTarget = _goals.fold<int>(0, (sum, g) => sum + g.target);
    final overallPct =
        totalTarget == 0 ? 0.0 : (totalSaved / totalTarget).clamp(0.0, 1.0);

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
        title: const Text('Savings Goals'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/savings-challenge'),
            icon: const Icon(Icons.local_fire_department_rounded, size: 18),
            label: const Text('Challenge'),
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
                  'Total Corpus Saved',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatInr(totalSaved),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${(overallPct * 100).round()}% of ${_formatInr(totalTarget)} combined target',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: overallPct,
                    minHeight: 10,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF34D399),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ...List.generate(_goals.length, (index) {
            final goal = _goals[index];
            final pct = goal.target == 0
                ? 0.0
                : (goal.saved / goal.target).clamp(0.0, 1.0);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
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
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: goal.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(goal.icon, color: goal.accent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              goal.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: FinoraColors.navy,
                              ),
                            ),
                            Text(
                              goal.eta,
                              style: TextStyle(
                                fontSize: 12,
                                color: FinoraColors.navy.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () => _addFunds(index),
                        child: const Text('+ Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        '${_formatInr(goal.saved)} / ${_formatInr(goal.target)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: FinoraColors.navy,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(pct * 100).round()}%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: goal.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 8,
                      backgroundColor: FinoraColors.navy.withValues(alpha: 0.09),
                      valueColor: AlwaysStoppedAnimation<Color>(goal.accent),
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

class _SavingsGoal {
  final String title;
  final int saved;
  final int target;
  final String eta;
  final IconData icon;
  final Color accent;

  const _SavingsGoal({
    required this.title,
    required this.saved,
    required this.target,
    required this.eta,
    required this.icon,
    required this.accent,
  });

  _SavingsGoal copyWith({int? saved}) {
    return _SavingsGoal(
      title: title,
      saved: saved ?? this.saved,
      target: target,
      eta: eta,
      icon: icon,
      accent: accent,
    );
  }
}
