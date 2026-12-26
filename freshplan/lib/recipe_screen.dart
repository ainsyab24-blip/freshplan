import 'package:flutter/material.dart';
import 'db_helper.dart';
import 'input_calc_screen.dart'; // foodGroups and groupColors

class RecipeScreen extends StatefulWidget {
  const RecipeScreen({super.key});
  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  late final Future<Map<String, List<Map<String, dynamic>>>> _load = _fetch();
  int _seed = 0; // each tap on "Try another" moves to the next food and recipe style

  // Saved foods that are not expired, grouped (already sorted by soonest expiry)
  Future<Map<String, List<Map<String, dynamic>>>> _fetch() async {
    final byGroup = {for (final g in foodGroups.keys) g: <Map<String, dynamic>>[]};
    for (final i in await DB.items()) {
      final g = i['category'];
      if (byGroup.containsKey(g) && daysLeft(DateTime.parse(i['expiry'])) >= 0) byGroup[g]!.add(i);
    }
    return byGroup;
  }

  Map<String, dynamic> _pick(List<Map<String, dynamic>> list) => list[_seed % list.length];

  List<(String, List<String>)> _recipes(String p, String f, String c) => [
        ('Stir-fry bowl with $p', [
          'Cook or reheat the $c.',
          'Wash and cut the $f and $p into small pieces.',
          'Heat a little oil in a pan and cook the $p for 5 to 7 minutes until fully cooked.',
          'Add the $f and stir for 2 to 3 minutes.',
          'Serve with the $c.',
        ]),
        ('Simple $p soup', [
          'Boil water with a pinch of salt.',
          'Add the $p and cook until fully done.',
          'Add the $f and simmer for 5 minutes.',
          'Cook the $c separately and serve it on the side.',
        ]),
        ('Fresh plate: $p, $f and $c', [
          'Cook the $p fully (grill, steam or pan-fry).',
          'Wash the $f and slice it. Eat fresh or lightly steamed.',
          'Prepare the $c.',
          'Arrange on a plate: half $f, a quarter $p, a quarter $c.',
        ]),
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('What can I cook?')),
        body: FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
          future: _load,
          builder: (_, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final data = snap.data!;
            final missing = ['Fiber', 'Protein', 'Carbs'].where((g) => data[g]!.isEmpty).toList();
            if (missing.isNotEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                      'You need at least one saved food from each group to get a recipe.\n\n'
                      'Still missing: ${missing.join(', ')}.\n\nUse "Check my food" to add them.',
                      textAlign: TextAlign.center),
                ),
              );
            }
            final f = _pick(data['Fiber']!), p = _pick(data['Protein']!), c = _pick(data['Carbs']!);
            final recipe = _recipes(p['name'], f['name'], c['name'])[_seed % 3];
            final fat = data['Fat']!.isEmpty ? null : data['Fat']!.first['name'];
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Text('Suku-Suku Separuh', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text('Half fruits and vegetables, a quarter protein, a quarter carbs',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              _Plate(fiber: f['name'], protein: p['name'], carbs: c['name']),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(recipe.$1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    for (var n = 0; n < recipe.$2.length; n++)
                      Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text('${n + 1}. ${recipe.$2[n]}')),
                    if (fat != null) ...[
                      const SizedBox(height: 8),
                      Text('Tip: you also have $fat (Fat group). Use only a small amount.',
                          style: const TextStyle(fontStyle: FontStyle.italic)),
                    ],
                  ]),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Used from your list (soonest expiry first):',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    for (final i in [f, p, c])
                      Text('• ${i['name']}: ${daysLeft(DateTime.parse(i['expiry']))} days left'),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                  onPressed: () => setState(() => _seed++),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try another recipe')),
            ]);
          },
        ),
      );
}

// Round plate: left half = Fiber, top right = Protein, bottom right = Carbs
class _Plate extends StatelessWidget {
  final String fiber, protein, carbs;
  const _Plate({required this.fiber, required this.protein, required this.carbs});

  Widget _label(Alignment a, String title, String food) => Align(
        alignment: a,
        child: SizedBox(
          width: 100,
          child: Text('$title\n$food',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      );

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 280,
          height: 280,
          child: Stack(children: [
            CustomPaint(size: const Size(280, 280), painter: _PlatePainter()),
            _label(const Alignment(-0.5, 0), '½ Fiber', fiber),
            _label(const Alignment(0.5, -0.5), '¼ Protein', protein),
            _label(const Alignment(0.5, 0.5), '¼ Carbs', carbs),
          ]),
        ),
      );
}

class _PlatePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2);
    void slice(double start, double sweep, Color color) {
      canvas.drawArc(rect, start, sweep, true, Paint()..color = color);
      canvas.drawArc(rect, start, sweep, true,
          Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 4);
    }

    const pi = 3.1415926535;
    slice(pi / 2, pi, groupColors['Fiber']!); // left half
    slice(-pi / 2, pi / 2, groupColors['Protein']!); // top right
    slice(0, pi / 2, groupColors['Carbs']!); // bottom right
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}