import 'package:flutter/material.dart';
import 'db_helper.dart';
import 'result_screen.dart';

// The four food groups and example foods the user can tap
const foodGroups = <String, List<String>>{
  'Carbs': ['Rice', 'Bread', 'Noodles', 'Oats', 'Potato'],
  'Protein': ['Chicken', 'Fish', 'Egg', 'Tofu', 'Beef'],
  'Fiber': ['Spinach', 'Broccoli', 'Apple', 'Banana', 'Carrot'],
  'Fat': ['Cooking oil', 'Butter', 'Cheese', 'Nuts', 'Avocado'],
};
const groupInfo = <String, String>{
  'Carbs': 'Gives you energy (grains and starchy food)',
  'Protein': 'Builds muscle (meat, fish, eggs, beans)',
  'Fiber': 'Good for digestion (fruits and vegetables)',
  'Fat': 'Healthy fats (oils, dairy, nuts). Eat the least.',
};
const groupIcons = <String, IconData>{
  'Carbs': Icons.rice_bowl,
  'Protein': Icons.egg_alt,
  'Fiber': Icons.eco,
  'Fat': Icons.opacity,
};
const groupColors = <String, Color>{
  'Carbs': Color(0xFFE08A1E),
  'Protein': Color(0xFFD64545),
  'Fiber': Color(0xFF3E9B4F),
  'Fat': Color(0xFFE6B800),
};

// Cuts the pyramid into a triangle shape
class _TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width / 2, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Triangle made of 4 tappable levels (top to bottom)
class FoodPyramid extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;
  const FoodPyramid({super.key, required this.selected, required this.onSelect});

  Widget _level(String group, int flex) {
    final isSelected = selected == group;
    final dimmed = selected != null && !isSelected;
    return Expanded(
      flex: flex,
      child: GestureDetector(
        onTap: () => onSelect(group),
        child: Container(
          width: double.infinity,
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: groupColors[group]!.withValues(alpha: dimmed ? 0.45 : 1),
            border: const Border(bottom: BorderSide(color: Colors.white, width: 3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isSelected ? Icons.check_circle : groupIcons[group], size: 16, color: Colors.white),
              const SizedBox(width: 4),
              Text(group,
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                      fontSize: isSelected ? 16 : 14)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 320,
          height: 260,
          child: ClipPath(
            clipper: _TriangleClipper(),
            child: Column(children: [
              _level('Fat', 3),
              _level('Protein', 3),
              _level('Fiber', 3),
              _level('Carbs', 3),
            ]),
          ),
        ),
      );
}

// Shared by the Input screen and the admin Edit screen
class FoodForm extends StatefulWidget {
  final Map<String, dynamic>? item;
  final String buttonText;
  final void Function(String name, double weight, DateTime expiry, String category) onSubmit;
  const FoodForm({super.key, this.item, required this.buttonText, required this.onSubmit});
  @override
  State<FoodForm> createState() => _FoodFormState();
}

class _FoodFormState extends State<FoodForm> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?['name']);
  late final _weight = TextEditingController(text: widget.item?['weight']?.toString());
  late DateTime? _expiry = widget.item == null ? null : DateTime.parse(widget.item!['expiry']);
  late final _date = TextEditingController(text: _expiry == null ? '' : fmt(_expiry!));
  late String? _group = foodGroups.containsKey(widget.item?['category']) ? widget.item!['category'] : null;
  bool _groupError = false;

  Future<void> _pick() async {
    final d = await showDatePicker(
        context: context, initialDate: _expiry ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2040));
    if (d != null) {
      _expiry = d;
      _date.text = fmt(d);
    }
  }

  void _submit() {
    final ok = _key.currentState!.validate();
    setState(() => _groupError = _group == null);
    if (ok && _group != null) widget.onSubmit(_name.text.trim(), double.parse(_weight.text), _expiry!, _group!);
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _key,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('1. Tap a level of the food pyramid', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          FoodPyramid(
            selected: _group,
            onSelect: (g) => setState(() {
              _group = g;
              _groupError = false;
            }),
          ),
          if (_groupError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Please choose a food group',
                  textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          if (_group != null) ...[
            const SizedBox(height: 12),
            Text(groupInfo[_group]!, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            const Text('Tap an example, or type your own below:',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
            Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
              for (final e in foodGroups[_group]!)
                ActionChip(label: Text(e), onPressed: () => setState(() => _name.text = e)),
            ]),
          ],
          const SizedBox(height: 16),
          const Text('2. Food details', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Item name'),
              validator: (v) => v!.trim().isEmpty ? 'Please enter the item name' : null),
          const SizedBox(height: 12),
          TextFormField(
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Weight in kg'),
              validator: (v) {
                final w = double.tryParse(v!);
                return w == null || !w.isFinite || w <= 0 ? 'Enter a weight more than 0' : null;
              }),
          const SizedBox(height: 12),
          TextFormField(
              controller: _date,
              readOnly: true,
              onTap: _pick,
              decoration: const InputDecoration(labelText: 'Expiry date', suffixIcon: Icon(Icons.calendar_today)),
              validator: (_) => _expiry == null ? 'Please choose the expiry date' : null),
          const SizedBox(height: 24),
          FilledButton(onPressed: _submit, child: Text(widget.buttonText)),
        ]),
      );
}

class InputCalcScreen extends StatelessWidget {
  const InputCalcScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Add food')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: FoodForm(
            buttonText: 'Calculate',
            onSubmit: (n, w, e, c) => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ResultScreen(name: n, weight: w, expiry: e, category: c))),
          ),
        ),
      );
}