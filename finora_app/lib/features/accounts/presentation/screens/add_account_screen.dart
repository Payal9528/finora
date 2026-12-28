import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class AddAccountScreen extends ConsumerStatefulWidget {
  const AddAccountScreen({super.key});

  @override
  ConsumerState<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends ConsumerState<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _identifierController = TextEditingController();
  final _ifscController = TextEditingController();
  final _balanceController = TextEditingController();
  final _limitController = TextEditingController();

  String _accountType = 'Bank';
  bool _setAsPrimaryUpi = true;
  bool _isSaving = false;
  String? _errorMessage;

  static const List<String> _types = ['Bank', 'UPI', 'Credit Card'];

  @override
  void dispose() {
    _nameController.dispose();
    _identifierController.dispose();
    _ifscController.dispose();
    _balanceController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  Future<void> _saveAccount() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    try {
      // TODO: POST account payload to Django REST API via AccountsRepository.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$_accountType account added to FINORA.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/accounts');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not save account. Please verify details and retry.';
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
    final isBank = _accountType == 'Bank';
    final isUpi = _accountType == 'UPI';
    final isCard = _accountType == 'Credit Card';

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
              context.go('/accounts');
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Add Account'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Link INR Source',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: FinoraColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Track bank balances, UPI handles, or RuPay/credit card dues manually without sharing net-banking passwords.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: FinoraColors.navy.withValues(alpha: 0.7),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  children: _types.map((type) {
                    final selected = _accountType == type;
                    return ChoiceChip(
                      label: Text(type),
                      selected: selected,
                      selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                      labelStyle: TextStyle(
                        color: selected ? FinoraColors.purple : FinoraColors.navy,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => setState(() {
                        _accountType = type;
                        _errorMessage = null;
                      }),
                    );
                  }).toList(),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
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
                const SizedBox(height: 18),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: isUpi ? 'Wallet / UPI Label' : 'Bank or Card Name',
                    hintText: isBank
                        ? 'HDFC Savings'
                        : isUpi
                            ? 'UPI Lite'
                            : 'SBI SimplySAVE RuPay',
                    prefixIcon: const Icon(Icons.account_balance_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().length < 2) {
                      return 'Enter an account label';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _identifierController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: isUpi
                        ? 'UPI ID'
                        : isCard
                            ? 'Last 4 Digits'
                            : 'Account Number / Last 4 Digits',
                    hintText: isUpi
                        ? 'name@okicici'
                        : isCard
                            ? '3088'
                            : '4821',
                    prefixIcon: Icon(
                      isUpi
                          ? Icons.alternate_email_rounded
                          : Icons.numbers_rounded,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    final v = (value ?? '').trim();
                    if (isUpi) {
                      if (!v.contains('@') || v.length < 5) {
                        return 'Enter a valid UPI ID (e.g. name@okaxis)';
                      }
                    } else if (v.length < 4) {
                      return 'Enter at least 4 digits';
                    }
                    return null;
                  },
                ),
                if (isBank) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _ifscController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      LengthLimitingTextInputFormatter(11),
                    ],
                    decoration: InputDecoration(
                      labelText: 'IFSC Code (Optional)',
                      hintText: 'HDFC0000123',
                      prefixIcon: const Icon(Icons.qr_code_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    validator: (value) {
                      final v = (value ?? '').trim().toUpperCase();
                      if (v.isEmpty) return null;
                      if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(v)) {
                        return 'Enter a valid 11-character IFSC code';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _balanceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: isCard ? TextInputAction.next : TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: InputDecoration(
                    labelText: isCard ? 'Current Outstanding (₹)' : 'Current Balance (₹)',
                    hintText: '25000',
                    prefixText: '₹ ',
                    prefixIcon: const Icon(Icons.currency_rupee_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    final parsed = double.tryParse((value ?? '').trim());
                    if (parsed == null || parsed < 0) {
                      return 'Enter a valid INR amount';
                    }
                    return null;
                  },
                ),
                if (isCard) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _limitController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Credit Limit (₹)',
                      hintText: '100000',
                      prefixText: '₹ ',
                      prefixIcon: const Icon(Icons.credit_card_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    validator: (value) {
                      final parsed = double.tryParse((value ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a valid credit limit';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                    value: _setAsPrimaryUpi,
                    onChanged: (v) => setState(() => _setAsPrimaryUpi = v),
                    title: Text(
                      isCard ? 'Include in due-date alerts' : 'Set as default for quick entry',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: FinoraColors.navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      isCard
                          ? 'Remind 3 days before statement due date'
                          : 'Pre-select this source on Add Transaction',
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveAccount,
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
                        : const Text(
                            'Save Account',
                            style: TextStyle(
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
