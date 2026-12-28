import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/bills_repository.dart';
import '../providers/bills_providers.dart';

Future<bool> showAddBillSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddBillSheet(),
  );
  return result ?? false;
}

class AddBillSheet extends ConsumerStatefulWidget {
  const AddBillSheet({super.key});

  @override
  ConsumerState<AddBillSheet> createState() => _AddBillSheetState();
}

class _AddBillSheetState extends ConsumerState<AddBillSheet> {
  final _formKey = GlobalKey<FormState>();
  final _billerController = TextEditingController();
  final _amountController = TextEditingController();
  final _dueDateController = TextEditingController();

  String _frequency = 'MONTHLY';
  String _category = 'Utilities';
  bool _autopayEnabled = true;

  static const _frequencies = <String>['MONTHLY', 'QUARTERLY', 'YEARLY'];
  static const _categories = <String>[
    'Utilities',
    'Rent',
    'Broadband',
    'Insurance',
  ];

  @override
  void initState() {
    super.initState();
    final defaultDue = DateTime.now().add(const Duration(days: 7));
    _dueDateController.text = _formatIsoDate(defaultDue);
  }

  @override
  void dispose() {
    _billerController.dispose();
    _amountController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  String _formatIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDueDate() async {
    final initial = DateTime.tryParse(_dueDateController.text.trim()) ??
        DateTime.now().add(const Duration(days: 7));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null && mounted) {
      setState(() => _dueDateController.text = _formatIsoDate(picked));
    }
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    final bill = RecurringBill(
      id: '',
      billerName: _billerController.text.trim(),
      amountInr: amount,
      dueDate: _dueDateController.text.trim(),
      frequency: _frequency,
      autopayEnabled: _autopayEnabled,
      category: _category,
      isPaid: false,
    );

    final ok = await ref.read(billMutationsProvider.notifier).addBill(bill);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mutationState = ref.watch(billMutationsProvider);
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
                'Add Recurring Bill',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF141829),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Schedule electricity, broadband, or rent with optional UPI AutoPay.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF646C85)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _billerController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Biller Name',
                  hintText: 'e.g. Tata Power, Airtel Fiber, House Rent',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Biller ka naam zaroori hai.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Amount (INR)',
                        prefixText: '₹ ',
                        hintText: '0.00',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final parsed = double.tryParse((value ?? '').trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Valid amount (> 0) enter karein.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _dueDateController,
                      readOnly: true,
                      onTap: _pickDueDate,
                      decoration: const InputDecoration(
                        labelText: 'Due Date',
                        suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Due date chunein.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Frequency',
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
                  for (final freq in _frequencies)
                    ChoiceChip(
                      label: Text(freq),
                      selected: _frequency == freq,
                      selectedColor: const Color(0xFF23184E),
                      labelStyle: TextStyle(
                        color: _frequency == freq
                            ? Colors.white
                            : const Color(0xFF141829),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _frequency = freq),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Category',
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
                  for (final cat in _categories)
                    ChoiceChip(
                      label: Text(cat),
                      selected: _category == cat,
                      selectedColor: const Color(0xFF5B21B6),
                      labelStyle: TextStyle(
                        color: _category == cat
                            ? Colors.white
                            : const Color(0xFF141829),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _category = cat),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Enable UPI AutoPay',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Due date par mandate automatically execute hoga.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF646C85)),
                ),
                value: _autopayEnabled,
                onChanged: mutationState.isLoading
                    ? null
                    : (val) => setState(() => _autopayEnabled = val),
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
                          'Save Mandate',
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
