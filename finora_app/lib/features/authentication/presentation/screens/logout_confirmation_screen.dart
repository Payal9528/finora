import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

class LogoutConfirmationScreen extends ConsumerStatefulWidget {
  const LogoutConfirmationScreen({super.key});

  @override
  ConsumerState<LogoutConfirmationScreen> createState() =>
      _LogoutConfirmationScreenState();
}

class _LogoutConfirmationScreenState
    extends ConsumerState<LogoutConfirmationScreen> {
  bool _clearBiometricCache = true;
  bool _isSigningOut = false;

  Future<void> _confirmLogout() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);

    try {
      // TODO: Clear JWT tokens & Riverpod auth state when ApiClient is wired.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      context.go('/login');
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: FinoraColors.lightBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close_rounded),
        ),
        title: const Text('Sign Out'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFFFCA5A5),
                    ),
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    size: 40,
                    color: Color(0xFFB91C1C),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Sign out of FINORA?',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: FinoraColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your INR accounts, budgets, and cloud ledger stay safe. You will need your credentials or OTP to sign back in.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: FinoraColors.navy.withValues(alpha: 0.72),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: FinoraColors.navy.withValues(alpha: 0.1),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: FinoraColors.purple.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.verified_user_rounded,
                            color: FinoraColors.purple,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Active Session',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: FinoraColors.navy,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'JWT refresh token will be revoked on this device',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: FinoraColors.navy.withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: FinoraColors.purple,
                      value: _clearBiometricCache,
                      onChanged: (v) => setState(() => _clearBiometricCache = v),
                      title: Text(
                        'Clear quick-unlock cache',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: FinoraColors.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Recommended on shared devices',
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _isSigningOut ? null : _confirmLogout,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB91C1C),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isSigningOut
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Yes, Sign Out',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: _isSigningOut
                      ? null
                      : () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FinoraColors.navy,
                    side: BorderSide(
                      color: FinoraColors.navy.withValues(alpha: 0.22),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Stay Signed In',
                    style: TextStyle(fontWeight: FontWeight.w600),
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
