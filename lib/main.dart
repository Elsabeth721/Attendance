import 'package:attendance_management_system/features/screen/splash_screen.dart'; 
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://uomnspcnvdcgasbzssgy.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVvbW5zcGNudmRjZ2FzYnpzc2d5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjkwNzg4MjcsImV4cCI6MjA4NDY1NDgyN30.ls6Th5G9RiozHLT1VOxFogYvnxXZZhqX_i4Sb_1l4lw',
        authOptions: const FlutterAuthClientOptions(
    autoRefreshToken: true,
  ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Attendance Management System',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const SimpleSplashScreen(), 
      debugShowCheckedModeBanner: false,
    );
  }
}