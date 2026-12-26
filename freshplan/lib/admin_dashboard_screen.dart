import 'package:flutter/material.dart';
import 'db_helper.dart';
import 'input_calc_screen.dart';
import 'notification_service.dart';

Future<bool> confirmDelete(BuildContext context, int id) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(title: const Text('Delete this record?'), actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
      TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
    ]),
  );
  if (yes != true) return false;
  await DB.deleteItem(id);
  await Notifier.cancel(id);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Record deleted')));
  }
  return true;
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Future<void> _edit(Map<String, dynamic> item) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditRecordScreen(item: item)));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('All records'), automaticallyImplyLeading: false, actions: [
          IconButton(tooltip: 'Log out', icon: const Icon(Icons.logout), onPressed: () => Navigator.pop(context)),
        ]),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: DB.items(),
          builder: (_, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final items = snap.data!;
            return Column(children: [
              Expanded(
                child: ListView(children: [
                  for (final i in items)
                    ListTile(
                      title: Text('${i['name']} (${i['weight']} kg)'),
                      subtitle: Text('${i['category'] ?? 'No group'} • Expires ${fmt(DateTime.parse(i['expiry']))}'
                          '${i['remind_at'] != null ? ' • reminder on' : ''}'),
                      onTap: () => _edit(i),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(i)),
                        IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              if (await confirmDelete(context, i['id']) && mounted) setState(() {});
                            }),
                      ]),
                    ),
                ]),
              ),
              SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: Text('Total records: ${items.length}'))),
            ]);
          },
        ),
      );
}

class EditRecordScreen extends StatelessWidget {
  final Map<String, dynamic> item;
  const EditRecordScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit record')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          FoodForm(
            item: item,
            buttonText: 'Update',
            onSubmit: (name, weight, expiry, category) async {
              final id = item['id'] as int;
              await DB.updateItem(id, name, weight, expiry, category);
              // Move or remove the reminder to match the new data
              if (item['remind_at'] != null) {
                await Notifier.cancel(id);
                await DB.setReminder(
                    id, daysLeft(expiry) < 0 ? null : await Notifier.schedule(id, name, expiry));
              }
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Record updated')));
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 12),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                if (await confirmDelete(context, item['id']) && context.mounted) Navigator.pop(context);
              },
              child: const Text('Delete')),
        ]),
      );
}