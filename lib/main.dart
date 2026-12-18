import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/gear_provider.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initializeIfConfigured();
  runApp(const GearShareApp());
}

class GearShareApp extends StatelessWidget {
  const GearShareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GearProvider(),
      child: MaterialApp(
        title: 'GearShare — Niche Hobby & Swap Hub',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFEA580C),
            primary: const Color(0xFFEA580C),
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: const Color(0xFFF7F6F2),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF0F172A),
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
