
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color purple = Color(0xFF6524C5);
  static const Color darkPurple = Color(0xFF48128A);
  static const Color background = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF17152B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 18,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(height: compact ? 8 : 22),

                          // Finance illustration
                          SizedBox(
                            height: compact ? 190 : 225,
                            width: double.infinity,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 260,
                                  height: 165,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0EAFE),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),

                                // Security badge
                                Positioned(
                                  left: 8,
                                  bottom: 48,
                                  child: _floatingBadge(
                                    icon: Icons.security_rounded,
                                    text: 'Secure',
                                    color: purple,
                                  ),
                                ),

                                // Money badge
                                Positioned(
                                  right: 10,
                                  top: 32,
                                  child: _floatingBadge(
                                    icon: Icons.trending_up_rounded,
                                    text: '+₹40,000',
                                    color: const Color(0xFF15966C),
                                  ),
                                ),

                                // Main wallet illustration
                                Container(
                                  width: 104,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: purple,
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: purple.withValues(alpha: 0.22),
                                        blurRadius: 22,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    children: [
                                      Positioned(
                                        left: 11,
                                        top: 11,
                                        child: Container(
                                          width: 68,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            color: Colors.white70,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                      const Positioned(
                                        right: 12,
                                        top: 38,
                                        child: Icon(
                                          Icons.circle,
                                          color: Color(0xFFE6D9FF),
                                          size: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: compact ? 12 : 22),

                          // Welcome heading
                          const Text(
                            'Welcome to',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textDark,
                              fontSize: 29,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),

                          const SizedBox(height: 2),

                          const Text(
                            'FINORA',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: purple,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),

                          const SizedBox(height: 16),

                          const Text(
                            'Manage your money smarter and easier with AI '
                            'insights, budgets & instant tracking.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF737386),
                              fontSize: 15,
                              height: 1.55,
                              fontWeight: FontWeight.w400,
                            ),
                          ),

                          SizedBox(height: compact ? 24 : 32),

                          // Get Started button
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF762DDF),
                                    Color(0xFF50159C),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(19),
                                boxShadow: [
                                  BoxShadow(
                                    color: purple.withValues(alpha: 0.23),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: () => context.go('/register'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(19),
                                  ),
                                ),
                                child: const Text(
                                  'Get Started',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Sign In button
                          TextButton(
                            onPressed: () => context.go('/login'),
                            style: TextButton.styleFrom(
                              foregroundColor: darkPurple,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 12,
                              ),
                            ),
                            child: const Text(
                              'Sign In',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),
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

  Widget _floatingBadge({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
