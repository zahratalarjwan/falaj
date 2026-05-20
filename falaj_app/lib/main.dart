import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/notification_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar_OM', null);
  await NotificationService().init();
  runApp(const FalajApp());
}

class FalajApp extends StatelessWidget {
  const FalajApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '????',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'OM'),
      supportedLocales: const [Locale('ar')],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Tajawal',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3A5F3A),
          primary: const Color(0xFF3A5F3A),
          secondary: const Color(0xFFC18A5A),
          background: const Color(0xFFF5F0E6),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
