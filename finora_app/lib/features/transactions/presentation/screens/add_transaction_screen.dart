import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _upiController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isExpense = true;
  String _paymentMode = 'UPI';
  String _accountSource = 'HDFC Savings •••• 4821';
  String _category = 'Food';
  bool _isRecurring = false;
  bool _isSaving = false;
  String? _errorMessage;

  static const List<int> _quickAmounts = [100, 500, 1000, 2500];
  static const List<String> _paymentModes = ['UPI', 'Bank', 'Card', 'Cash'];
  static const List<String> _accounts = [
    'HDFC Savings •••• 4821',
    'ICICI Salary •••• 9104',
    'UPI Lite Wallet',
    'RuPay Card •••• 3088',
  ];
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
    _amountController.dispose();
    _merchantController.dispose();
    _upiController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveTransaction() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    try {
      // TODO: POST transaction to Django REST API via TransactionsRepository.
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_isExpense ? 'Expense' : 'Income'} saved in $_accountSource.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _amountController.clear();
      _merchantController.clear();
      _upiController.clear();
      _noteController.clear();
      context.go('/transactions');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not save transaction. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: FinoraColors.lightBackground,
      appBar: AppBar(
        backgroundColor: FinoraColors.lightBackground,
        elevation: 0,
        title: const Text('Record Entry'),
        actions: [
          TextButton(
            onPressed: () {
              _formKey.currentState?.reset();
              _amountController.clear();
              _merchantController.clear();
              _upiController.clear();
              _noteController.clear();
              setState(() => _errorMessage = null);
            },
            child: const Text('Clear'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: FinoraColors.navy.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TypeTab(
                          label: 'Expense (Debit)',
                          selected: _isExpense,
                          activeColor: FinoraColors.navy,
                          onTap: () => setState(() => _isExpense = true),
                        ),
                      ),
                      Expanded(
                        child: _TypeTab(
                          label: 'Income (Credit)',
                          selected: !_isExpense,
                          activeColor: const Color(0xFF059669),
                          onTap: () => setState(() => _isExpense = false),
                        ),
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
                        'Amount (INR)',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: FinoraColors.navy.withValues(alpha: 0.65),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: _isExpense
                              ? FinoraColors.navy
                              : const Color(0xFF059669),
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: const InputDecoration(
                          prefixText: '₹ ',
                          hintText: '0.00',
                          border: InputBorder.none,
                        ),
                        validator: (value) {
                          final amount = double.tryParse((value ?? '').trim());
                          if (amount == null || amount <= 0) {
                            return 'Enter an amount greater than ₹0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _quickAmounts.map((amt) {
                          return ActionChip(
                            label: Text('₹$amt'),
                            onPressed: () {
                              _amountController.text = amt.toString();
                              setState(() {});
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFF991B1B),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Payment Mode',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: FinoraColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _paymentModes.map((mode) {
                    final selected = _paymentMode == mode;
                    return ChoiceChip(
                      label: Text(mode),
                      selected: selected,
                      selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                      labelStyle: TextStyle(
                        color: selected ? FinoraColors.purple : FinoraColors.navy,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => setState(() => _paymentMode = mode),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _accountSource,
                  decoration: InputDecoration(
                    labelText: 'Account / Wallet',
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: _accounts
                      .map((acc) => DropdownMenuItem(value: acc, child: Text(acc)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _accountSource = val);
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Category',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: FinoraColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _categories.map((cat) {
                    final selected = _category == cat;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      selectedColor: FinoraColors.navy.withValues(alpha: 0.12),
                      labelStyle: TextStyle(
                        color: FinoraColors.navy,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => setState(() => _category = cat),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _merchantController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Merchant / Payee',
                    hintText: 'Swiggy, Zomato, Metro, Client',
                    prefixIcon: const Icon(Icons.storefront_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter merchant or payee name';
                    }
                    return null;
                  },
                ),
                if (_paymentMode == 'UPI') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _upiController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'UPI ID / Reference (Optional)',
                      hintText: 'merchant@okaxis',
                      prefixIcon: const Icon(Icons.qr_code_2_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteController,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: 'Note (Optional)',
                    hintText: 'Lunch with team, GST split, etc.',
                    prefixIcon: const Icon(Icons.notes_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: FinoraColors.navy.withValues(alpha: 0.08),
                    ),
                  ),
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: FinoraColors.purple,
                    value: _isRecurring,
                    onChanged: (v) => setState(() => _isRecurring = v),
                    title: const Text(
                      'Repeat monthly',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: FinoraColors.navy,
                      ),
                    ),
                    subtitle: const Text('Useful for SIP, rent, or subscriptions'),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveTransaction,
                    style: FilledButton.styleFrom(
                      backgroundColor: FinoraColors.purple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isExpense ? 'Save Expense' : 'Save Income',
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
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _TypeTab({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected
                ? Colors.white
                : FinoraColors.navy.withValues(alpha: 0.65),
          ),
        ),
      ),
    );
  }
}
