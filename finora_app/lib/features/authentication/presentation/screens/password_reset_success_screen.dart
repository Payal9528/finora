
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PasswordResetSuccessScreen extends StatelessWidget {
  const PasswordResetSuccessScreen({super.key});

  static const Color purple = Color(0xFF6425C5);
  static const Color darkPurple = Color(0xFF501A9C);
  static const Color textDark = Color(0xFF17152B);
  static const Color green = Color(0xFF20B978);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 30,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Success illustration
                          Container(
                            width: 116,
                            height: 116,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F9F0),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: green.withValues(alpha: 0.12),
                                  blurRadius: 24,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: green,
                              size: 72,
                            ),
                          ),

                          const SizedBox(height: 34),

                          const Text(
                            'Password Reset!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textDark,
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const SizedBox(height: 14),

                          const Text(
                            'Your password has been successfully '
                            'updated. You can now log in with your '
                            'new password.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF858594),
                              fontSize: 15,
                              height: 1.6,
                            ),
                          ),

                          const SizedBox(height: 38),

                          // Login button
                          Container(
                            width: double.infinity,
                            height: 60,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF762DDF),
                                  darkPurple,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(17),
                              boxShadow: [
                                BoxShadow(
                                  color: purple.withValues(alpha: 0.20),
                                  blurRadius: 16,
                                  offset: const Offset(0, 7),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: () {
                                context.go('/login');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(17),
                                ),
                              ),
                              child: const Text(
                                'Go to Login',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 25),

                          const Text(
                            'FINORA',
                            style: TextStyle(
                              color: purple,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'Plan • Save • Grow',
                            style: TextStyle(
                              color: Color(0xFF9999A8),
                              fontSize: 12,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

