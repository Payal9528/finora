import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../accounts/presentation/providers/accounts_providers.dart';
import '../../data/transactions_repository.dart';
import '../providers/transactions_providers.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key});

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _utrController = TextEditingController();
  final _categoryController = TextEditingController(text: 'General');

  String? _selectedAccountId;
  String _entryType = 'DEBIT';
  String _paymentRail = 'UPI';

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _utrController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Object? _readProp(Object account, String propName) {
    final dynamic d = account;
    try {
      switch (propName) {
        case 'id':
          return d.id;
        case 'bankName':
          return d.bankName;
        case 'institutionName':
          return d.institutionName;
        case 'accountName':
          return d.accountName;
        case 'label':
          return d.label;
        case 'mask':
          return d.mask;
        case 'accountMask':
          return d.accountMask;
        case 'maskedNumber':
          return d.maskedNumber;
        case 'accountNumber':
          return d.accountNumber;
        case 'balanceInr':
          return d.balanceInr;
        case 'balance':
          return d.balance;
        case 'availableBalance':
          return d.availableBalance;
        case 'currentBalance':
          return d.currentBalance;
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  String _accountId(Object account) {
    final id = _readProp(account, 'id');
    return id?.toString() ?? '';
  }

  String _accountTitle(Object account) {
    final rawName = _readProp(account, 'bankName') ??
        _readProp(account, 'institutionName') ??
        _readProp(account, 'accountName') ??
        _readProp(account, 'label') ??
        'Account';
    final name = rawName.toString().trim();

    final rawMask = _readProp(account, 'mask') ??
        _readProp(account, 'accountMask') ??
        _readProp(account, 'maskedNumber') ??
        _readProp(account, 'accountNumber') ??
        '';
    final mask = rawMask.toString().trim();
    final cleanMask = mask.isEmpty
        ? ''
        : (mask.length > 4 ? mask.substring(mask.length - 4) : mask);

    return cleanMask.isEmpty ? name : '$name ••$cleanMask';
  }

  double? _tryParseBalance(Object account) {
    final raw = _readProp(account, 'balanceInr') ??
        _readProp(account, 'balance') ??
        _readProp(account, 'availableBalance') ??
        _readProp(account, 'currentBalance');
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString().replaceAll(',', '').trim());
  }

  String _formatInr(double amount) {
    final isNegative = amount < 0;
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    final formattedInt = intPart.length <= 3
        ? intPart
        : '${intPart.substring(0, intPart.length - 3).replaceAllMapped(
            RegExp(r'\B(?=(\d{2})+(?!\d))'),
            (match) => ',',
          )},${intPart.substring(intPart.length - 3)}';

    return '${isNegative ? '-' : ''}₹$formattedInt.$decPart';
  }

  Object? _resolveSelectedAccount(List<Object> accounts) {
    if (accounts.isEmpty) return null;
    if (_selectedAccountId == null) return accounts.first;
    for (final acc in accounts) {
      if (_accountId(acc) == _selectedAccountId) return acc;
    }
    return accounts.first;
  }

  String _accountLabel(Object account) {
    final base = _accountTitle(account);
    final balance = _tryParseBalance(account);
    if (balance == null) return base;
    return '$base • ${_formatInr(balance)}';
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = double.parse(_amountController.text.trim());

    final rawAccounts = ref.read(accountsListProvider).asData?.value ?? const [];
    final accounts = rawAccounts.cast<Object>();
    final selectedAccount = _resolveSelectedAccount(accounts);
    final effectiveAccountId =
        selectedAccount != null ? _accountId(selectedAccount) : '';

    final tx = LedgerTransaction(
      id: '',
      accountId: effectiveAccountId,
      title: _titleController.text.trim(),
      category: _categoryController.text.trim().isEmpty
          ? 'General'
          : _categoryController.text.trim(),
      entryType: _entryType,
      paymentRail: _paymentRail,
      amountInr: amount,
      utrRef: _utrController.text.trim(),
      notes: '',
      occurredAt: DateTime.now().toIso8601String(),
    );

    final ok = await ref
        .read(transactionMutationsProvider.notifier)
        .addTransaction(tx);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entry save nahi ho saki.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(transactionMutationsProvider).isLoading;
    final accountsAsync = ref.watch(accountsListProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final rawAccounts = accountsAsync.asData?.value ?? const [];
    final accounts = rawAccounts.cast<Object>();
    final selectedAccount = _resolveSelectedAccount(accounts);
    final selectedBalance =
        selectedAccount != null ? _tryParseBalance(selectedAccount) : null;
    final enteredAmount = double.tryParse(_amountController.text.trim());

    final showInsufficientDebitWarning = _entryType == 'DEBIT' &&
        selectedBalance != null &&
        enteredAmount != null &&
        enteredAmount > 0 &&
        enteredAmount > selectedBalance;

    final effectiveDelta = enteredAmount == null
        ? 0.0
        : (_entryType == 'CREDIT' ? enteredAmount : -enteredAmount);
    final estimatedBalance =
        selectedBalance == null ? null : selectedBalance + effectiveDelta;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add Ledger Entry',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF23184E),
                ),
              ),
              const SizedBox(height: 14),
              accountsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(color: Color(0xFF23184E)),
                ),
                error: (_, _) => Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Linked accounts load nahi hue.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(accountsListProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
                data: (loadedRaw) {
                  final loadedAccounts = loadedRaw.cast<Object>();
                  if (loadedAccounts.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Koi linked bank account nahi mila — default ledger entry save hogi.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF646C85),
                        ),
                      ),
                    );
                  }

                  final currentValue = loadedAccounts
                          .any((a) => _accountId(a) == _selectedAccountId)
                      ? _selectedAccountId
                      : _accountId(loadedAccounts.first);

                  return DropdownButtonFormField<String>(
                    initialValue: currentValue,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Linked Bank Account',
                      prefixIcon: Icon(Icons.account_balance_rounded),
                    ),
                    items: [
                      for (final acc in loadedAccounts)
                        DropdownMenuItem<String>(
                          value: _accountId(acc),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _accountTitle(acc),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF141829),
                                  ),
                                ),
                              ),
                              if (_tryParseBalance(acc) != null) ...[
                                const SizedBox(width: 10),
                                Text(
                                  _formatInr(_tryParseBalance(acc)!),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF5B21B6),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                    selectedItemBuilder: (context) => [
                      for (final acc in loadedAccounts)
                        Text(
                          _accountLabel(acc),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF141829),
                          ),
                        ),
                    ],
                    onChanged: isSaving
                        ? null
                        : (val) => setState(() => _selectedAccountId = val),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Account select karein.'
                        : null,
                  );
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Merchant / Title'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Title zaroori hai.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Amount (INR)',
                  prefixText: '₹ ',
                ),
                validator: (v) {
                  final parsed = double.tryParse((v ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Valid amount enter karein.';
                  }
                  return null;
                },
              ),
              if (selectedBalance != null && selectedAccount != null) ...[
                const SizedBox(height: 10),
                _BalancePreviewCard(
                  accountTitle: _accountTitle(selectedAccount),
                  currentBalanceText: _formatInr(selectedBalance),
                  estimatedBalanceText: _formatInr(
                    estimatedBalance ?? selectedBalance,
                  ),
                  isDebit: _entryType == 'DEBIT',
                  isOverdraft: showInsufficientDebitWarning,
                ),
              ],
              if (showInsufficientDebitWarning) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB45309),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'DEBIT amount (${_formatInr(enteredAmount)}) selected account balance (${_formatInr(selectedBalance)}) se zyada hai. Shortfall: ${_formatInr(enteredAmount - selectedBalance)}.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _entryType,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: const [
                        DropdownMenuItem(value: 'DEBIT', child: Text('DEBIT')),
                        DropdownMenuItem(value: 'CREDIT', child: Text('CREDIT')),
                      ],
                      onChanged: isSaving
                          ? null
                          : (v) => setState(() => _entryType = v ?? 'DEBIT'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _paymentRail,
                      decoration: const InputDecoration(labelText: 'Rail'),
                      items: const [
                        DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                        DropdownMenuItem(value: 'IMPS', child: Text('IMPS')),
                        DropdownMenuItem(value: 'NEFT', child: Text('NEFT')),
                        DropdownMenuItem(value: 'RTGS', child: Text('RTGS')),
                        DropdownMenuItem(value: 'CARD', child: Text('CARD')),
                      ],
                      onChanged: isSaving
                          ? null
                          : (v) => setState(() => _paymentRail = v ?? 'UPI'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _utrController,
                decoration:
                    const InputDecoration(labelText: 'UTR / Ref (Optional)'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: isSaving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF23184E),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          showInsufficientDebitWarning
                              ? 'Save Anyway (Overdraft)'
                              : 'Save & Refresh Ledger',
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

class _BalancePreviewCard extends StatelessWidget {
  const _BalancePreviewCard({
    required this.accountTitle,
    required this.currentBalanceText,
    required this.estimatedBalanceText,
    required this.isDebit,
    required this.isOverdraft,
  });

  final String accountTitle;
  final String currentBalanceText;
  final String estimatedBalanceText;
  final bool isDebit;
  final bool isOverdraft;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        isOverdraft ? const Color(0xFFF59E0B) : const Color(0xFFE7E9F2);
    final bgColor =
        isOverdraft ? const Color(0xFFFFFBEB) : const Color(0xFFF6F7FB);
    final deltaColor = isOverdraft
        ? const Color(0xFFB45309)
        : (isDebit ? const Color(0xFFB91C1C) : const Color(0xFF0F766E));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  accountTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF5B21B6),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Current: $currentBalanceText',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_rounded,
            size: 16,
            color: Color(0xFF646C85),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Estimated',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF646C85),
                ),
              ),
              Text(
                estimatedBalanceText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: deltaColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}