import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class ShareExpenseScreen extends ConsumerStatefulWidget {
  const ShareExpenseScreen({super.key});

  @override
  ConsumerState<ShareExpenseScreen> createState() => _ShareExpenseScreenState();
}

class _ShareExpenseScreenState extends ConsumerState<ShareExpenseScreen> {
  final TextEditingController _titleController =
      TextEditingController(text: 'Dinner at Connaught Place');
  final TextEditingController _amountController =
      TextEditingController(text: '2400');

  bool _equalSplit = true;
  bool _isSaving = false;

  final List<_SplitMember> _members = [
    _SplitMember(name: 'Aarav (You)', upi: 'aarav@okhdfcbank', share: 600, included: true),
    _SplitMember(name: 'Rohan', upi: 'rohan@okicici', share: 600, included: true),
    _SplitMember(name: 'Priya', upi: 'priya@ybl', share: 600, included: true),
    _SplitMember(name: 'Neha', upi: 'neha@paytm', share: 600, included: true),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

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

  void _recalculateEqual() {
    final total = int.tryParse(_amountController.text.trim()) ?? 0;
    final activeIndices = [
      for (var i = 0; i < _members.length; i++)
        if (_members[i].included) i,
    ];
    if (activeIndices.isEmpty) return;

    final baseShare = total ~/ activeIndices.length;
    final remainder = total % activeIndices.length;

    for (var i = 0; i < _members.length; i++) {
      _members[i] = _members[i].copyWith(share: 0);
    }
    for (var idx = 0; idx < activeIndices.length; idx++) {
      final mIdx = activeIndices[idx];
      final bonus = idx < remainder ? 1 : 0;
      _members[mIdx] = _members[mIdx].copyWith(share: baseShare + bonus);
    }
  }

  Future<void> _copySummary() async {
    final total = int.tryParse(_amountController.text.trim()) ?? 0;
    final title = _titleController.text.trim().isEmpty
        ? 'Shared Expense'
        : _titleController.text.trim();
    final lines = <String>[
      'FINORA Split: $title (${_formatInr(total)})',
      for (final m in _members.where((e) => e.included))
        '- ${m.name}: ${_formatInr(m.share)} (${m.upi})',
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('UPI settlement summary copied.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _recordSplit() async {
    final total = int.tryParse(_amountController.text.trim()) ?? 0;
    if (total <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid INR total above ₹0.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      // TODO: POST split settlement to Django REST API.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Split expense saved to FINORA.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/transactions');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_equalSplit) _recalculateEqual();

    final total = int.tryParse(_amountController.text.trim()) ?? 0;
    final allocated = _members
        .where((m) => m.included)
        .fold<int>(0, (sum, m) => sum + m.share);
    final diff = total - allocated;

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
              context.go('/transactions');
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Share Expense'),
        actions: [
          IconButton(
            onPressed: _copySummary,
            tooltip: 'Copy UPI summary',
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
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
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Expense Title',
                      prefixIcon: const Icon(Icons.receipt_long_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Total Bill (INR)',
                      prefixText: '₹ ',
                      prefixIcon: const Icon(Icons.currency_rupee_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Equal Split')),
                    selected: _equalSplit,
                    selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                    labelStyle: TextStyle(
                      color: _equalSplit ? FinoraColors.purple : FinoraColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() {
                      _equalSplit = true;
                      _recalculateEqual();
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Custom INR')),
                    selected: !_equalSplit,
                    selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                    labelStyle: TextStyle(
                      color: !_equalSplit ? FinoraColors.purple : FinoraColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _equalSplit = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...List.generate(_members.length, (i) {
              final m = _members[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: FinoraColors.navy.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    Checkbox(
                      activeColor: FinoraColors.purple,
                      value: m.included,
                      onChanged: (v) {
                        setState(() {
                          _members[i] = m.copyWith(included: v ?? false);
                          if (_equalSplit) _recalculateEqual();
                        });
                      },
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: FinoraColors.navy,
                            ),
                          ),
                          Text(
                            m.upi,
                            style: TextStyle(
                              fontSize: 12,
                              color: FinoraColors.navy.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_equalSplit)
                      Text(
                        m.included ? _formatInr(m.share) : '₹0',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: FinoraColors.navy,
                        ),
                      )
                    else
                      SizedBox(
                        width: 96,
                        child: TextFormField(
                          enabled: m.included,
                          initialValue: m.share.toString(),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.right,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            prefixText: '₹',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) {
                            final parsed = int.tryParse(val.trim()) ?? 0;
                            setState(() {
                              _members[i] = m.copyWith(share: parsed);
                            });
                          },
                        ),
                      ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: diff == 0
                    ? const Color(0xFFD1FAE5)
                    : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                diff == 0
                    ? 'Balanced: ${_formatInr(allocated)} allocated across active members.'
                    : 'Difference: ${diff > 0 ? '${_formatInr(diff)} unassigned' : '${_formatInr(diff.abs())} over total'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: FinoraColors.navy,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isSaving ? null : _recordSplit,
                style: FilledButton.styleFrom(
                  backgroundColor: FinoraColors.purple,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _isSaving ? 'Saving...' : 'Save & Share Split',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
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

class _SplitMember {
  final String name;
  final String upi;
  final int share;
  final bool included;

  const _SplitMember({
    required this.name,
    required this.upi,
    required this.share,
    required this.included,
  });

  _SplitMember copyWith({int? share, bool? included}) {
    return _SplitMember(
      name: name,
      upi: upi,
      share: share ?? this.share,
      included: included ?? this.included,
    );
  }
}
