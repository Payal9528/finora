import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class TransactionDetailsScreen extends ConsumerStatefulWidget {
  const TransactionDetailsScreen({super.key});

  @override
  ConsumerState<TransactionDetailsScreen> createState() =>
      _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState
    extends ConsumerState<TransactionDetailsScreen> {
  String _category = 'Food';
  final TextEditingController _noteController =
      TextEditingController(text: 'Lunch order • UPI auto-tagged');
  bool _isDeleting = false;

  static const List<String> _categories = [
    'Food',
    'Bills',
    'Shopping',
    'Travel',
    'Salary',
    'Rent',
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _copyUtr(String utr) async {
    await Clipboard.setData(ClipboardData(text: utr));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('UTR reference copied to clipboard.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction?'),
        content: const Text(
          'This removes the entry from your FINORA ledger and recalculates your account balance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      // TODO: DELETE transaction via Django REST API.
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction deleted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/transactions');
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const utr = '436219847521';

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
        title: const Text('Transaction Details'),
        actions: [
          IconButton(
            onPressed: () => _copyUtr(
              'Swiggy • UPI | -₹485.00 | UTR $utr | HDFC •••• 4821',
            ),
            tooltip: 'Copy summary',
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: FinoraColors.navy.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: FinoraColors.purple.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.fastfood_rounded,
                      color: FinoraColors.purple,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Swiggy • UPI',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: FinoraColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'swiggy@axisbank',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FinoraColors.navy.withValues(alpha: 0.62),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '-₹485.00',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: FinoraColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Completed • Debit',
                      style: TextStyle(
                        color: Color(0xFF065F46),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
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
                  const _MetaRow(label: 'Date & Time', value: '28 Dec 2026, 1:15 PM'),
                  const Divider(height: 20),
                  const _MetaRow(label: 'Payment Mode', value: 'UPI AutoPay / Intent'),
                  const Divider(height: 20),
                  const _MetaRow(label: 'Account', value: 'HDFC Savings •••• 4821'),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Text(
                        'UTR / Ref No.',
                        style: TextStyle(
                          color: FinoraColors.navy.withValues(alpha: 0.62),
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        utr,
                        style: TextStyle(
                          color: FinoraColors.navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => _copyUtr(utr),
                        child: const Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: FinoraColors.purple,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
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
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Notes',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/share-expense'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: FinoraColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.group_add_outlined, size: 18),
                    label: const Text('Split Expense'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isDeleting ? null : _confirmDelete,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB91C1C),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(_isDeleting ? 'Deleting...' : 'Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: FinoraColors.navy.withValues(alpha: 0.62),
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            color: FinoraColors.navy,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
