
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color primary = Color(0xFF5422B5);
  static const Color background = Color(0xFFF7F5FC);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF5422B5),
                  Color(0xFF8439EA),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.person,
                    size: 38,
                    color: primary,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome to FINORA',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Your Financial Profile',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Manage your account and preferences',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'ACCOUNT',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 10),

          _menuItem(
            context,
            Icons.account_balance_wallet_outlined,
            'My Accounts',
            'Manage your financial accounts',
            '/accounts',
          ),

          _menuItem(
            context,
            Icons.subscriptions_outlined,
            'Subscriptions & EMI',
            'Manage recurring payments',
            '/subscriptions',
          ),

          const SizedBox(height: 20),

          const Text(
            'PREFERENCES & SECURITY',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 10),

          _menuItem(
            context,
            Icons.settings_outlined,
            'App Settings',
            'Customize your FINORA app',
            '/settings',
          ),

          _menuItem(
            context,
            Icons.security_outlined,
            'Security & Privacy',
            'Manage security settings',
            '/security',
          ),

          _menuItem(
            context,
            Icons.language,
            'Language',
            'Choose your preferred language',
            '/language',
          ),

          _menuItem(
            context,
            Icons.notifications_outlined,
            'Notifications',
            'Manage notification preferences',
            '/notifications',
          ),

          const SizedBox(height: 20),

          const Text(
            'FINORA SERVICES',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 10),

          _menuItem(
            context,
            Icons.workspace_premium_outlined,
            'Upgrade to Premium',
            'Explore premium features',
            '/upgrade-premium',
          ),

          _menuItem(
            context,
            Icons.help_outline,
            'Help & Support',
            'Get help with FINORA',
            '/help-support',
          ),

          _menuItem(
            context,
            Icons.info_outline,
            'About FINORA',
            'Learn more about the app',
            '/about',
          ),

          const SizedBox(height: 20),

          _menuItem(
            context,
            Icons.logout,
            'Logout',
            'Sign out of your account',
            '/logout',
            isLogout: true,
          ),

          const SizedBox(height: 24),

          const Center(
            child: Text(
              'FINORA • Your Money, Your Control',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  static Widget _menuItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    String route, {
    bool isLogout = false,
  }) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        leading: CircleAvatar(
          backgroundColor: isLogout
              ? Colors.red.shade50
              : const Color(0xFFF0E9FF),
          child: Icon(
            icon,
            color: isLogout ? Colors.red : primary,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isLogout ? Colors.red : Colors.black87,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 15,
          color: Colors.grey,
        ),
        onTap: () {
          context.go(route);
        },
      ),
    );
  }
}
