import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isTyping = false;

  static const List<String> _quickPrompts = [
    'Where did my UPI go?',
    'Safe-to-spend today',
    'Food budget status',
    'Emergency fund check',
  ];

  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      text:
          'Namaste Aarav! I can summarize your INR spends, flag UPI spikes, and check budget headroom. Ask anything or tap a prompt below.',
      isUser: false,
      actionLabel: 'Open Budgets',
      actionRoute: '/budgets',
    ),
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _buildReply(String prompt) {
    final p = prompt.toLowerCase();
    if (p.contains('upi')) {
      return 'This month you recorded ₹11,845 across UPI intents. Top merchants: Swiggy (₹4,220), DMart (₹2,340), and BESCOM AutoPay (₹1,620).';
    }
    if (p.contains('safe') || p.contains('spend')) {
      return 'Based on ₹14,155 budget headroom and 3 days left in the cycle, a comfortable daily discretionary cap is ~₹1,400 (excluding rent & EMIs).';
    }
    if (p.contains('food')) {
      return 'Food & Dining is at ₹8,450 of ₹10,000 (84.5%). ₹1,550 remains—consider capping delivery orders to ₹350/day.';
    }
    if (p.contains('emergency') || p.contains('fund')) {
      return 'Your Emergency Fund is at ₹1,65,000 of ₹2,40,000 (69%). Adding ₹6,250/month keeps you on track for Aug 2027.';
    }
    return 'Got it. On your current INR ledger (₹84,500 inflow vs ₹36,445 spend), your savings rate is ~56.8%. Want to review ledger entries or reports?';
  }

  Future<void> _sendPrompt(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isTyping) return;

    setState(() {
      _messages.add(_ChatMessage(text: trimmed, isUser: true));
      _isTyping = true;
    });
    _inputController.clear();
    _scrollToBottom();

    // TODO: Route through Django REST API AI insight endpoint when wired.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    final reply = _buildReply(trimmed);
    final route = trimmed.toLowerCase().contains('report')
        ? '/reports'
        : trimmed.toLowerCase().contains('upi')
            ? '/transactions'
            : '/budgets';
    final label = route == '/transactions'
        ? 'View Ledger'
        : route == '/reports'
            ? 'Open Reports'
            : 'Adjust Budgets';

    setState(() {
      _messages.add(
        _ChatMessage(
          text: reply,
          isUser: false,
          actionLabel: label,
          actionRoute: route,
        ),
      );
      _isTyping = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 140,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: FinoraColors.purple.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 17,
                color: FinoraColors.purple,
              ),
            ),
            const SizedBox(width: 10),
            const Text('FINORA Co-Pilot'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final prompt = _quickPrompts[index];
                  return ActionChip(
                    label: Text(
                      prompt,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => _sendPrompt(prompt),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isTyping && index == _messages.length) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          'Analyzing INR ledger...',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: FinoraColors.navy.withValues(alpha: 0.65),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    );
                  }

                  final msg = _messages[index];
                  return Align(
                    alignment:
                        msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 320),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: msg.isUser ? FinoraColors.navy : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: msg.isUser
                            ? null
                            : Border.all(
                                color: FinoraColors.navy.withValues(alpha: 0.08),
                              ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg.text,
                            style: TextStyle(
                              color: msg.isUser ? Colors.white : FinoraColors.navy,
                              height: 1.45,
                              fontSize: 13.5,
                            ),
                          ),
                          if (!msg.isUser && msg.actionRoute != null) ...[
                            const SizedBox(height: 10),
                            InkWell(
                              onTap: () => context.push(msg.actionRoute!),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    msg.actionLabel ?? 'Open',
                                    style: const TextStyle(
                                      color: FinoraColors.purple,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 15,
                                    color: FinoraColors.purple,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(
                    color: FinoraColors.navy.withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _sendPrompt,
                      decoration: InputDecoration(
                        hintText: 'Ask about UPI, budgets, or savings...',
                        filled: true,
                        fillColor: FinoraColors.lightBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _isTyping
                        ? null
                        : () => _sendPrompt(_inputController.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: FinoraColors.purple,
                      minimumSize: const Size(50, 50),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final String? actionLabel;
  final String? actionRoute;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.actionLabel,
    this.actionRoute,
  });
}
