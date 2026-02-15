import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_application_motaba/web%20dashboard/sign_in_dash.dart';

import 'firebase_options.dart'; // 👈 اتأكد الملف موجود في lib

import 'package:flutter_application_motaba/web dashboard/layout_page.dart';
import 'mobile app/splash_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔥 تهيئة Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      home: kIsWeb
          ? const DashboardSignInPage() // لو Web
          : const SplashScreen(),   // لو Mobile
    );
  }
}
