import 'package:flutter/material.dart';
import 'admin_login_screen.dart';
import 'db_helper.dart';
import 'input_calc_screen.dart';
import 'recipe_screen.dart';

class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key});
  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  @override
  void initState() {
    super.initState();
    // Check once the screen has appeared
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkExpiring());
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    setState(() {}); // refresh the total on return
    _checkExpiring();
  }

  String _label(int days) =>
      days == 0 ? 'expires TODAY' : days == 1 ? 'expires tomorrow' : 'expires in $days days';

  // Popup warning for food with 3 days or less left
  Future<void> _checkExpiring() async {
    final soon = await DB.expiringSoon();
    if (soon.isEmpty || !mounted) return;
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 48),
        title: const Text('Expiring soon!'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Eat these within 3 days:'),
              const SizedBox(height: 8),
              for (final i in soon)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• ${i['name']} – ${_label(daysLeft(DateTime.parse(i['expiry'])))}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  Widget _card(IconData icon, String text) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Icon(icon, size: 36, color: Colors.green),
              const SizedBox(height: 8),
              Text(text, textAlign: TextAlign.center),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('FreshPlan'), actions: [
          IconButton(
              tooltip: 'Admin',
              icon: const Icon(Icons.admin_panel_settings),
              onPressed: () => _open(const AdminLoginScreen())),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: const Color(0xFFBF8B2E), borderRadius: BorderRadius.circular(16)),
            child: const Text('SDG 12: Responsible Consumption\nBuy wisely. Eat in time. Waste less.',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FutureBuilder<double>(
              future: DB.totalSaved(),
              builder: (_, s) => _card(Icons.eco, '${(s.data ?? 0).toStringAsFixed(2)} kg\nfood still saveable'),
            ),
            _card(Icons.lightbulb, 'Tip: eat the oldest food first'),
          ]),
        ]),
               bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                  onPressed: () => _open(const RecipeScreen()),
                  icon: const Icon(Icons.restaurant_menu),
                  label: const Text('What can I cook?')),
              const SizedBox(height: 8),
              FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                  onPressed: () => _open(const InputCalcScreen()),
                  child: const Text('Check my food')),
            ]),
          ),
        ),
      );
}