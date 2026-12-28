import 'package:flutter/material.dart';

class ShareExpenseScreen extends StatefulWidget {
  const ShareExpenseScreen({super.key});

  @override
  State<ShareExpenseScreen> createState() => _ShareExpenseScreenState();
}

class _ShareExpenseScreenState extends State<ShareExpenseScreen> {
  static const Color kPrimary = Color(0xFF5B21B6);
  static const Color kAccent = Color(0xFF7C3AED);
  static const Color kBg = Color(0xFFF6F4FF);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: Text('Share Expense'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kPrimary, kAccent]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FINORA',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Split bills fairly with members',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [const TextField(keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Expense Amount')), const SizedBox(height: 16), ElevatedButton(onPressed: () {}, child: const Text('Split Equally'))]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
