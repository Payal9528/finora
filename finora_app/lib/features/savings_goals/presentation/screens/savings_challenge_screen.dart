import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class SavingsChallengeScreen extends ConsumerStatefulWidget {
  const SavingsChallengeScreen({super.key});

  @override
  ConsumerState<SavingsChallengeScreen> createState() =>
      _SavingsChallengeScreenState();
}

class _SavingsChallengeScreenState
    extends ConsumerState<SavingsChallengeScreen> {
  int _selectedRuleIndex = 1;
  final List<bool> _completedDays = [
    true, true, true, true, true, true, true,
    true, true, true, false, false, false, false,
  ];

  static const List<_ChallengeRule> _rules = [
    _ChallengeRule(label: '₹50 / Day', amount: 50),
    _ChallengeRule(label: '₹100 / Day', amount: 100),
    _ChallengeRule(label: '₹500 / Week', amount: 500),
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

  int get _currentStreak {
    var streak = 0;
    for (final done in _completedDays) {
      if (done) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rule = _rules[_selectedRuleIndex];
    final completedCount = _completedDays.where((e) => e).length;
    final savedAmount = completedCount * rule.amount;
    final targetAmount = _completedDays.length * rule.amount;
    final pct = targetAmount == 0
        ? 0.0
        : (savedAmount / targetAmount).clamp(0.0, 1.0);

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
              context.go('/savings-goals');
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Savings Challenge'),
      ),
      body: ListView(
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
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            color: Color(0xFFFBBF24),
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$_currentStreak-Day Streak',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$completedCount/${_completedDays.length} done',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  _formatInr(savedAmount),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sprint target: ${_formatInr(targetAmount)} (${rule.label})',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: pct,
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
          Text(
            'Challenge Rule',
            style: theme.textTheme.titleSmall?.copyWith(
              color: FinoraColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(_rules.length, (i) {
              final selected = _selectedRuleIndex == i;
              return ChoiceChip(
                label: Text(_rules[i].label),
                selected: selected,
                selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                labelStyle: TextStyle(
                  color: selected ? FinoraColors.purple : FinoraColors.navy,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                onSelected: (_) => setState(() => _selectedRuleIndex = i),
              );
            }),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                '14-Day Check-In Grid',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: FinoraColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                'Tap to toggle',
                style: TextStyle(
                  fontSize: 12,
                  color: FinoraColors.navy.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _completedDays.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              final done = _completedDays[index];
              return InkWell(
                onTap: () => setState(() {
                  _completedDays[index] = !done;
                }),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: done ? FinoraColors.purple : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: done
                          ? FinoraColors.purple
                          : FinoraColors.navy.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'D${index + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: done ? Colors.white : FinoraColors.navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Icon(
                        done
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 16,
                        color: done
                            ? const Color(0xFF34D399)
                            : FinoraColors.navy.withValues(alpha: 0.4),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () {
                final nextIdx = _completedDays.indexWhere((e) => !e);
                if (nextIdx == -1) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All 14 challenge days completed!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                setState(() => _completedDays[nextIdx] = true);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Day ${nextIdx + 1} marked done (${rule.label}).',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: FinoraColors.navy,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.bolt_rounded),
              label: const Text(
                'Log Today\'s Deposit',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeRule {
  final String label;
  final int amount;

  const _ChallengeRule({required this.label, required this.amount});
}
