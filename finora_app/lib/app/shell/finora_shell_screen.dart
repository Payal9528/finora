import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/accounts/presentation/screens/accounts_screen.dart';
import '../../features/accounts/presentation/widgets/add_account_sheet.dart';
import '../../features/bills/presentation/screens/bills_screen.dart';
import '../../features/bills/presentation/widgets/add_bill_sheet.dart';
import '../../features/transactions/presentation/screens/transactions_screen.dart';
import '../../features/transactions/presentation/widgets/add_transaction_sheet.dart';

class FinoraShellScreen extends ConsumerStatefulWidget {
  const FinoraShellScreen({
    super.key,
    this.initialIndex = 0,
  });

  final int initialIndex;

  @override
  ConsumerState<FinoraShellScreen> createState() => _FinoraShellScreenState();
}

class _FinoraShellScreenState extends ConsumerState<FinoraShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 2).toInt();
  }

  Future<void> _onFabPressed() async {
    bool saved = false;
    String successMessage = '';

    switch (_currentIndex) {
      case 0:
        saved = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const AddAccountSheet(),
            ) ??
            false;
        successMessage = 'Bank / UPI account linked.';
        break;
      case 1:
        saved = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const AddTransactionSheet(),
            ) ??
            false;
        successMessage = 'Ledger transaction recorded.';
        break;
      case 2:
        saved = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const AddBillSheet(),
            ) ??
            false;
        successMessage = 'Recurring bill / AutoPay saved.';
        break;
    }

    if (!mounted || !saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(successMessage)),
    );
  }

  String get _fabLabel {
    switch (_currentIndex) {
      case 0:
        return 'Add Account';
      case 1:
        return 'Add Entry';
      case 2:
        return 'Add Bill';
      default:
        return 'Add';
    }
  }

  IconData get _fabIcon {
    switch (_currentIndex) {
      case 0:
        return Icons.account_balance_rounded;
      case 1:
        return Icons.add_card_rounded;
      case 2:
        return Icons.receipt_long_rounded;
      default:
        return Icons.add_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          AccountsScreen(),
          TransactionsScreen(),
          BillsScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onFabPressed,
        backgroundColor: const Color(0xFF23184E),
        foregroundColor: Colors.white,
        elevation: 6,
        icon: Icon(_fabIcon),
        label: Text(
          _fabLabel,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFEDE9FE),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? const Color(0xFF23184E)
                  : const Color(0xFF646C85),
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected
                  ? const Color(0xFF23184E)
                  : const Color(0xFF646C85),
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Accounts',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Ledger',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_repeat_outlined),
              selectedIcon: Icon(Icons.event_repeat_rounded),
              label: 'Bills',
            ),
          ],
        ),
      ),
    );
  }
}
