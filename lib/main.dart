import 'package:attendance_management_system/features/screen/splash_screen.dart'; 
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://onafbfpruhjoyljzponz.supabase.co',
    anonKey:
      "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9uYWZiZnBydWhqb3lsanpwb256Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzAwMTgyODAsImV4cCI6MjA4NTU5NDI4MH0.zoE9YpQe51Y72XJ7a5NL5SbRLQt6Vn25M_JTyu5N0PU",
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