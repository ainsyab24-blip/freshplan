import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'info_screen.dart';
import 'notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  } else if (defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  await Notifier.init();
  runApp(MaterialApp(
    title: 'FreshPlan',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorSchemeSeed: Colors.green,
      scaffoldBackgroundColor: Colors.transparent, // lets the background show
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white, // keeps text fields easy to read
      ),
    ),
    // Wraps every screen with the background image
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/background.jpg', fit: BoxFit.cover),
        // White layer so the text stays readable. Lower 0.85 to show more pattern.
        Container(color: Colors.white.withOpacity(0.85)),
        child!,
      ],
    ),
    home: const InfoScreen(),
  ));
}