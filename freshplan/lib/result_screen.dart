import 'package:flutter/material.dart';
import 'db_helper.dart';
import 'notification_service.dart';

class ResultScreen extends StatefulWidget {
  final String name;
  final double weight;
  final DateTime expiry;
  final String category;
  const ResultScreen(
      {super.key, required this.name, required this.weight, required this.expiry, required this.category});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _remind = false, _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    var message = 'Saved successfully';
    try {
      final id = await DB.addItem(widget.name, widget.weight, widget.expiry, widget.category);
      if (_remind) {
        try {
          await DB.setReminder(id, await Notifier.schedule(id, widget.name, widget.expiry));
        } catch (_) {
          message = 'Saved, but the reminder could not be set';
        }
      }
      navigator.popUntil((r) => r.isFirst);
    } catch (_) {
      message = 'Could not save. Please try again';
      if (mounted) setState(() => _saving = false);
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _box(String label, String value, Color color) => Card(
        color: color,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Text(value, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.black)),
            Text(label, style: const TextStyle(color: Colors.black)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final days = daysLeft(widget.expiry);
    final expired = days < 0;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.name} (${widget.category})')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _box(expired ? 'days since expiry' : 'days left', '${days.abs()}',
            expired ? Colors.red.shade100 : Colors.green.shade100),
        _box('food waste saved if eaten in time', '${(expired ? 0 : widget.weight).toStringAsFixed(2)} kg',
            Colors.amber.shade100),
        SwitchListTile(
            title: const Text('Remind me before expiry'),
            value: _remind,
            onChanged: expired ? null : (v) => setState(() => _remind = v)),
        const SizedBox(height: 16),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Save to my list')),
      ]),
    );
  }
}