import 'package:flutter/material.dart';
import 'data/local/database.dart';
import 'data/local/seed/default_categories_seed.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  await seedDefaultCategoriesIfEmpty(db);

  final categories = await db.select(db.categories).get();
  debugPrint('Seeded categories count: ${categories.length}'); // ควรได้ 18 (12 expense + 6 income)

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Phase 1: Local DB OK'))),
    );
  }
}
