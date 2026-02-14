import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_application_motaba/mobile%20app/riegester_page.dart';
import 'package:flutter_application_motaba/mobile%20app/sign_in_page.dart';

// 🔥 استدعاء صفحة تسجيل الدخول (هتعملها أنت بعدين)


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

  // 🔥 متغيرات جاهزة تتربط بعدين بلوحة التحكم
  String appName = "متابعة";
  //String subTitle = "نظام إدارة السلوك";
  String copyrightText = "جميع الحقوق محفوظة";

  String logoPath = "assets/img/image1.png";

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // 🔹 Animation
    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

    _fadeAnimation =
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    _controller.forward();

    // 🔹 الانتقال بعد ثانيتين
    Timer(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    final size = MediaQuery.of(context).size;
    final logoSize = size.width * 0.32;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        body: SafeArea(
  child: FadeTransition(
    opacity: _fadeAnimation,
    child: SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Column(
        children: [

          // 🔷 الجزء الأوسط (في النص بالظبط)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  Container(
                    width: logoSize,
                    height: logoSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Image.asset(
                        logoPath,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  Text(
                    appName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: "Tajawal",
                      fontSize: size.width * 0.09,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1D4ED8),
                    ),
                  ),

                  const SizedBox(height: 8),

                  /*Text(
                    subTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: "Tajawal",
                      fontSize: size.width * 0.04,
                      color: Colors.black54,
                    ),
                  ),*/
                ],
              ),
            ),
          ),

          // 🔹 الجزء السفلي
          Padding(
            padding: EdgeInsets.only(bottom: size.height * 0.05),
            child: Column(
              children: [

                const CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Color(0xFF1D4ED8),
                ),

                const SizedBox(height: 20),

                Text(
                  copyrightText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: "Tajawal",
                    fontSize: 13,
                    color: Colors.black45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
),

      ),
    );
  }
}
