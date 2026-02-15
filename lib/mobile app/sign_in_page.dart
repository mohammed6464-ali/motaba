import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_application_motaba/mobile app/home_page_student.dart';
import 'package:flutter_application_motaba/mobile app/home_page_supervisor.dart';
import 'package:flutter_application_motaba/mobile app/riegester_page.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

  final _formKey = GlobalKey<FormState>();

  String userType = "student";

  final TextEditingController idController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool obscurePassword = true;
  bool isLoading = false;

  // ================= LOGIN FUNCTION =================

  Future<void> loginUser() async {

    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {

      QuerySnapshot query;

      // 🔎 البحث حسب النوع
      if (userType == "student") {
        query = await FirebaseFirestore.instance
            .collection("users")
            .where("universityId", isEqualTo: idController.text.trim())
            .where("userType", isEqualTo: "student")
            .get();
      } else {
        query = await FirebaseFirestore.instance
            .collection("users")
            .where("phone", isEqualTo: idController.text.trim())
            .where("userType", isEqualTo: "supervisor")
            .get();
      }

      if (query.docs.isEmpty) {
        throw Exception("User not found");
      }

      String email = query.docs.first["email"];

      // تسجيل دخول فعلي بالإيميل والباسورد
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: passwordController.text.trim(),
      );

      // التنقل حسب النوع
      if (userType == "student") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const StudentHomePage(),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const SupervisorHomePage(),
          ),
        );
      }

    } catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("بيانات الدخول غير صحيحة")),
      );

    } finally {
      setState(() => isLoading = false);
    }
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {

    final size = MediaQuery.of(context).size;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.transparent,
          centerTitle: true,
          title: const Text(
            "تسجيل الدخول",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: size.width * 0.06,
              vertical: 20,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                children: [

                  // 🔷 اختيار النوع
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _userTypeButton(
                            title: "طالب",
                            value: "student",
                          ),
                        ),
                        Expanded(
                          child: _userTypeButton(
                            title: "مشرف",
                            value: "supervisor",
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // 🔑 الحقل الأساسي (رقم جامعي أو جوال)
                  _buildInput(
                    controller: idController,
                    hint: userType == "student"
                        ? "الرقم الأكاديمي"
                        : "رقم الهوية",
                    icon: userType == "student"
                        ? Icons.school_outlined
                        : Icons.numbers_rounded,
                  ),

                  const SizedBox(height: 18),

                  // 🔐 Password
                  TextFormField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    style: const TextStyle(fontFamily: "Tajawal"),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "هذا الحقل مطلوب";
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                      ),
                      hintText: "كلمة المرور",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 35),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      onPressed: isLoading ? null : loginUser,
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "دخول",
                              style: TextStyle(
                                fontFamily: "Tajawal",
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      "ليس لديك حساب؟ إنشاء حساب",
                      style: TextStyle(
                        fontFamily: "Tajawal",
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1D4ED8),
                      ),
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

  // ================= BUTTON =================

  Widget _userTypeButton({
    required String title,
    required String value,
  }) {

    final isSelected = userType == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          userType = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1D4ED8) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontFamily: "Tajawal",
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.black54,
          ),
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return "هذا الحقل مطلوب";
        }
        return null;
      },
      style: const TextStyle(fontFamily: "Tajawal"),
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
