import 'package:flutter/material.dart';
import 'admin_dashboard_screen.dart';
import 'db_helper.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});
  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  Future<void> _login() async {
    final ok = await DB.login(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _error = ok ? null : 'Wrong email or password');
    if (!ok) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login successful')));
    _password.clear();
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Admin login')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Icon(Icons.eco, size: 96, color: Colors.green),
          const SizedBox(height: 24),
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 12),
          TextField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(labelText: 'Password', errorText: _error)),
          const SizedBox(height: 24),
          FilledButton(onPressed: _login, child: const Text('Log in')),
        ]),
      );
}
