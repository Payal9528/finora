import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  String _filter = 'All';

  static const List<String> _filters = ['All', 'Unread', 'Bills', 'UPI'];

  final List<_AlertItem> _alerts = [
    _AlertItem(
      title: 'BESCOM Bill Due in 2 Days',
      body: '₹1,620 AutoPay scheduled on HDFC Savings •••• 4821.',
      timeLabel: '18m ago',
      category: 'Bills',
      route: '/bills',
      isRead: false,
      icon: Icons.bolt_rounded,
      accent: Color(0xFFD97706),
    ),
    _AlertItem(
      title: 'Food Budget at 84.5%',
      body: '₹8,450 spent out of ₹10,000 monthly target.',
      timeLabel: '2h ago',
      category: 'Bills',
      route: '/budgets',
      isRead: false,
      icon: Icons.pie_chart_rounded,
      accent: FinoraColors.purple,
    ),
    _AlertItem(
      title: 'UPI Debit • Swiggy',
      body: '-₹485.00 completed • UTR 436219847521.',
      timeLabel: 'Today, 1:15 PM',
      category: 'UPI',
      route: '/transaction-details',
      isRead: true,
      icon: Icons.qr_code_2_rounded,
      accent: FinoraColors.navy,
    ),
    _AlertItem(
      title: 'Salary Credit Confirmed',
      body: '+₹84,500.00 credited to ICICI Bank •••• 9104.',
      timeLabel: '25 Dec',
      category: 'UPI',
      route: '/transactions',
      isRead: true,
      icon: Icons.account_balance_rounded,
      accent: Color(0xFF059669),
    ),
  ];

  void _markAllRead() {
    setState(() {
      for (var i = 0; i < _alerts.length; i++) {
        _alerts[i] = _alerts[i].copyWith(isRead: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _alerts.where((a) => !a.isRead).length;
    final visible = _alerts.where((a) {
      if (_filter == 'Unread') return !a.isRead;
      if (_filter == 'Bills') return a.category == 'Bills';
      if (_filter == 'UPI') return a.category == 'UPI';
      return true;
    }).toList();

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
        title: Row(
          children: [
            const Text('Notifications'),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: FinoraColors.purple,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: unreadCount == 0 ? null : _markAllRead,
            child: const Text('Read All'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final f = _filters[index];
                final selected = _filter == f;
                return ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  selectedColor: FinoraColors.purple.withValues(alpha: 0.16),
                  labelStyle: TextStyle(
                    color: selected ? FinoraColors.purple : FinoraColors.navy,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  onSelected: (_) => setState(() => _filter = f),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Center(
                child: Text(
                  'No alerts in this view.',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: FinoraColors.navy,
                  ),
                ),
              ),
            )
          else
            ...visible.map((alert) {
              final actualIndex = _alerts.indexOf(alert);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: alert.isRead
                        ? FinoraColors.navy.withValues(alpha: 0.07)
                        : FinoraColors.purple.withValues(alpha: 0.35),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  onTap: () {
                    setState(() {
                      _alerts[actualIndex] = alert.copyWith(isRead: true);
                    });
                    context.push(alert.route);
                  },
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: alert.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(alert.icon, color: alert.accent, size: 22),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          alert.title,
                          style: TextStyle(
                            fontWeight: alert.isRead
                                ? FontWeight.w600
                                : FontWeight.w800,
                            color: FinoraColors.navy,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (!alert.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: FinoraColors.purple,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 3),
                      Text(
                        alert.body,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: FinoraColors.navy.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.timeLabel,
                        style: TextStyle(
                          fontSize: 11,
                          color: FinoraColors.navy.withValues(alpha: 0.48),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AlertItem {
  final String title;
  final String body;
  final String timeLabel;
  final String category;
  final String route;
  final bool isRead;
  final IconData icon;
  final Color accent;

  const _AlertItem({
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.category,
    required this.route,
    required this.isRead,
    required this.icon,
    required this.accent,
  });

  _AlertItem copyWith({bool? isRead}) {
    return _AlertItem(
      title: title,
      body: body,
      timeLabel: timeLabel,
      category: category,
      route: route,
      isRead: isRead ?? this.isRead,
      icon: icon,
      accent: accent,
    );
  }
}
