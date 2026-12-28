import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/accounts_repository.dart';
import '../providers/accounts_providers.dart';

Future<bool> showAddAccountSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddAccountSheet(),
  );
  return result ?? false;
}

class AddAccountSheet extends ConsumerStatefulWidget {
  const AddAccountSheet({super.key});

  @override
  ConsumerState<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends ConsumerState<AddAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _bankNameController = TextEditingController();
  final _maskedNumberController = TextEditingController(text: '•••• 1048');
  final _balanceController = TextEditingController(text: '0');
  final _ifscController = TextEditingController();
  final _upiIdController = TextEditingController();

  String _accountType = 'SAVINGS';
  bool _isPrimary = false;

  static const _accountTypes = <String>[
    'SAVINGS',
    'UPI_WALLET',
    'RUPAY_CARD',
  ];

  static final _ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
  static final _upiRegex = RegExp(r'^[\w.\-]{2,}@[a-zA-Z]{2,}$');

  @override
  void dispose() {
    _bankNameController.dispose();
    _maskedNumberController.dispose();
    _balanceController.dispose();
    _ifscController.dispose();
    _upiIdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final balance = double.tryParse(_balanceController.text.trim()) ?? 0;
    final account = BankAccount(
      id: '',
      bankName: _bankNameController.text.trim(),
      accountType: _accountType,
      maskedNumber: _maskedNumberController.text.trim(),
      balanceInr: balance,
      ifsc: _ifscController.text.trim().toUpperCase(),
      upiId: _upiIdController.text.trim().toLowerCase(),
      isPrimary: _isPrimary,
    );

    final ok = await ref
        .read(accountMutationsProvider.notifier)
        .addAccount(account);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mutationState = ref.watch(accountMutationsProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: const EdgeInsets.only(top: 48),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6DAE8),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Link Bank / UPI Account',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF141829),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Add IFSC, UPI handle, and opening INR balance.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF646C85)),
              ),
              const SizedBox(height: 14),
              const Text(
                'Account Type',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF141829),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final type in _accountTypes)
                    ChoiceChip(
                      label: Text(type.replaceAll('_', ' ')),
                      selected: _accountType == type,
                      selectedColor: const Color(0xFF23184E),
                      labelStyle: TextStyle(
                        color: _accountType == type
                            ? Colors.white
                            : const Color(0xFF141829),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _accountType = type),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _bankNameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Bank / Wallet Name',
                  hintText: 'e.g. HDFC Bank, SBI, Kotak 811',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Bank ya wallet ka naam zaroori hai.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _maskedNumberController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Masked Number',
                        hintText: '•••• 1048',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 4) {
                          return 'Min 4 chars';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _balanceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Opening Balance',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final parsed = double.tryParse((value ?? '').trim());
                        if (parsed == null || parsed < 0) {
                          return 'Valid balance enter karein.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ifscController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  LengthLimitingTextInputFormatter(11),
                ],
                decoration: const InputDecoration(
                  labelText: 'IFSC Code',
                  hintText: 'e.g. HDFC0001234',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final code = (value ?? '').trim().toUpperCase();
                  if (code.isEmpty) return null;
                  if (!_ifscRegex.hasMatch(code)) {
                    return 'Valid 11-char IFSC enter karein (e.g. SBIN0001234).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _upiIdController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'UPI ID',
                  hintText: 'e.g. rahul@okhdfcbank',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final handle = (value ?? '').trim();
                  if (handle.isEmpty) return null;
                  if (!_upiRegex.hasMatch(handle)) {
                    return 'Valid UPI handle enter karein (e.g. name@bank).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Set as Primary Account',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Default UPI debit aur AutoPay mandates ke liye use hoga.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF646C85)),
                ),
                value: _isPrimary,
                onChanged: mutationState.isLoading
                    ? null
                    : (val) => setState(() => _isPrimary = val),
              ),
              if (mutationState.hasError) ...[
                const SizedBox(height: 6),
                Text(
                  mutationState.error.toString(),
                  style: const TextStyle(
                    color: Color(0xFFB91C1C),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: mutationState.isLoading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF23184E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: mutationState.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save Account',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
