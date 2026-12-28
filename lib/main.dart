import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core.dart';
import 'screens.dart';

final store = Store();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(MaterialApp(
    title: 'My AI Studio',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF0B0A12),
      colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B3DFF),
          secondary: const Color(0xFF2F9BFF),
          brightness: Brightness.dark),
    ),
    home: const Shell(),
  ));
}
