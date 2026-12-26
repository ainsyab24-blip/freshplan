import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// Date-only difference, so the time of day does not matter
int daysLeft(DateTime expiry) {
  final now = DateTime.now();
  return DateTime.utc(expiry.year, expiry.month, expiry.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
}

String fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';

class DB {
  static Database? _db;

  static Future<Database> get db async => _db ??= await openDatabase(
        join(await getDatabasesPath(), 'freshplan.db'),
        version: 2,
        onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: (d, v) async {
          await d.execute('CREATE TABLE admins(id INTEGER PRIMARY KEY, email TEXT UNIQUE, password TEXT)');
          await d.execute('CREATE TABLE food_items(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, weight REAL, expiry TEXT, category TEXT)');
          await d.execute('CREATE TABLE reminders(id INTEGER PRIMARY KEY AUTOINCREMENT, item_id INTEGER, remind_at TEXT, '
              'FOREIGN KEY(item_id) REFERENCES food_items(id) ON DELETE CASCADE)');
          // Demo admin account
          await d.insert('admins', {'email': 'admin@freshplan.com', 'password': 'admin123'});
        },
        onUpgrade: (d, oldV, newV) async {
          if (oldV < 2) await d.execute('ALTER TABLE food_items ADD COLUMN category TEXT');
        },
      );

  static Future<bool> login(String email, String password) async =>
      (await (await db).query('admins', where: 'email = ? AND password = ?', whereArgs: [email, password])).isNotEmpty;

  // CREATE
  static Future<int> addItem(String name, double weight, DateTime expiry, String category) async =>
      (await db).insert('food_items',
          {'name': name, 'weight': weight, 'expiry': expiry.toIso8601String(), 'category': category});

  // READ (joined with reminders)
  static Future<List<Map<String, dynamic>>> items() async => (await db).rawQuery(
      'SELECT f.*, r.remind_at FROM food_items f LEFT JOIN reminders r ON r.item_id = f.id ORDER BY f.expiry');

  static Future<double> totalSaved() async {
    var total = 0.0;
    for (final i in await items()) {
      if (daysLeft(DateTime.parse(i['expiry'])) >= 0) total += i['weight'];
    }
    return total;
  }

  // Items with 0 to 3 days left
  static Future<List<Map<String, dynamic>>> expiringSoon() async =>
      (await items()).where((i) {
        final d = daysLeft(DateTime.parse(i['expiry']));
        return d >= 0 && d <= 3;
      }).toList();

  // UPDATE
  static Future<void> updateItem(int id, String name, double weight, DateTime expiry, String category) async =>
      (await db).update('food_items',
          {'name': name, 'weight': weight, 'expiry': expiry.toIso8601String(), 'category': category},
          where: 'id = ?', whereArgs: [id]);

  // DELETE (reminder is removed by cascade)
  static Future<void> deleteItem(int id) async => (await db).delete('food_items', where: 'id = ?', whereArgs: [id]);

  static Future<void> setReminder(int itemId, DateTime? at) async {
    final d = await db;
    await d.delete('reminders', where: 'item_id = ?', whereArgs: [itemId]);
    if (at != null) await d.insert('reminders', {'item_id': itemId, 'remind_at': at.toIso8601String()});
  }
}