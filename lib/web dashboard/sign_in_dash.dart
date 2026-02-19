import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_motaba/web%20dashboard/layout_page.dart';

class DashboardSignInPage extends StatefulWidget {
  const DashboardSignInPage({super.key});

  @override
  State<DashboardSignInPage> createState() =>
      _DashboardSignInPageState();
}

class _DashboardSignInPageState
    extends State<DashboardSignInPage> {

  final _formKey = GlobalKey<FormState>();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final TextEditingController emailController =
      TextEditingController();
  final TextEditingController passwordController =
      TextEditingController();
  final TextEditingController secretCodeController =
      TextEditingController();

  bool obscurePassword = true;
  bool isLoading = false;
  bool obscureSecretCode = true;


  // ================= SIGN IN FUNCTION =================

  Future<void> signIn() async {

    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {

      UserCredential userCredential =
          await _auth.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final uid = userCredential.user!.uid;

      final userDoc = await _firestore
    .collection("dashboard_admin")
    .doc(uid)
    .get();

      if (!userDoc.exists) {
        throw Exception("User not found");
      }

      final data = userDoc.data()!;

      if (data["secretCode"] !=
          secretCodeController.text.trim()) {

        await _auth.signOut();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "الرمز السري غير صحيح",
              style: TextStyle(fontFamily: "Tajawal"),
            ),
            backgroundColor: Colors.red,
          ),
        );

        setState(() => isLoading = false);
        return;
      }

      // 🔥 الدخول للداشبورد
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const DashboardLayout(),
        ),
      );

    } on FirebaseAuthException catch (e) {

      String message = "حدث خطأ";

      if (e.code == 'user-not-found') {
        message = "لا يوجد مستخدم بهذا البريد";
      } else if (e.code == 'wrong-password') {
        message = "كلمة المرور غير صحيحة";
      } else if (e.code == 'invalid-email') {
        message = "البريد غير صالح";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style:
                const TextStyle(fontFamily: "Tajawal"),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => isLoading = false);
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {

    final size = MediaQuery.of(context).size;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        body: SafeArea(
          child: Column(
            children: [

              // ================= HEADER =================

              Container(
                height: size.height * 0.28,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF2D6CDF),
                      Color(0xFF1D4ED8),
                    ],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(40),
                  ),
                ),
                child: const Center(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.dashboard,
                        size: 55,
                        color: Colors.white,
                      ),
                      SizedBox(height: 10),
                      Text(
                        "تسجيل دخول ",
                        style: TextStyle(
                          fontFamily: "Tajawal",
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // ================= FORM =================

              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: size.width * 0.08),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [

                      _buildField(
                        controller: emailController,
                        hint: "البريد الإلكتروني",
                        icon: Icons.email_outlined,
                        validator: (value) {
                          if (value == null ||
                              value.isEmpty) {
                            return "أدخل البريد";
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      TextFormField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        validator: (value) {
                          if (value == null ||
                              value.isEmpty) {
                            return "أدخل كلمة المرور";
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          prefixIcon:
                              const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off),
                            onPressed: () {
                              setState(() {
                                obscurePassword =
                                    !obscurePassword;
                              });
                            },
                          ),
                          hintText: "كلمة المرور",
                          filled: true,
                          fillColor: Colors.white,
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                                    18),
                            borderSide:
                                BorderSide.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      TextFormField(
  controller: secretCodeController,
  obscureText: obscureSecretCode,
  validator: (value) {
    if (value == null || value.isEmpty) {
      return "أدخل الرمز السري";
    }
    return null;
  },
  decoration: InputDecoration(
    prefixIcon: const Icon(
      Icons.security,
      color: Colors.amber,
    ),
    suffixIcon: IconButton(
      icon: Icon(
        obscureSecretCode
            ? Icons.visibility
            : Icons.visibility_off,
        color: Colors.amber,
      ),
      onPressed: () {
        setState(() {
          obscureSecretCode = !obscureSecretCode;
        });
      },
    ),
    hintText: "الرمز السري",
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
  ),
),

                      const SizedBox(height: 30),

                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          style:
                              ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF1D4ED8),
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                      25),
                            ),
                          ),
                          onPressed:
                              isLoading ? null : signIn,
                          child: isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  "دخول الداشبورد",
                                  style: TextStyle(
                                    fontFamily:
                                        "Tajawal",
                                    fontSize: 18,
                                    fontWeight:
                                        FontWeight.bold,
                                    color:
                                        Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}


