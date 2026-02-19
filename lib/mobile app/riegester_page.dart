import 'package:flutter/material.dart';
import 'package:flutter_application_motaba/mobile%20app/sign_in_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {

  final _formKey = GlobalKey<FormState>();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String userType = "student";

  final TextEditingController emailController = TextEditingController();
  final TextEditingController universityIdController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();

  bool obscurePassword = true;

  bool isEmailValid = false;
  bool isPhoneValid = false;
  bool isPasswordValid = false;
  bool isMobileValid = false;

  bool isLoading = false;

  final emailRegex =
      RegExp(r'^[a-zA-Z0-9._%+-]+@(gmail\.com|yahoo\.com|outlook\.com)$');

final phoneRegex = RegExp(r'^\d{8,10}$'); // من 8 إلى 10 أرقام
final passwordRegex = RegExp(r'^.{6,}$'); // أي حاجة فوق 6 حروف


  // ================= REGISTER FUNCTION =================
Future<void> registerUser() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() {
    isLoading = true;
  });

  try {

    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final mobile = mobileController.text.trim();
    final universityId = universityIdController.text.trim();

    // 🔎 التحقق من رقم الهوية
    final phoneCheck = await _firestore
        .collection("users")
        .where("phone", isEqualTo: phone)
        .get();

    if (phoneCheck.docs.isNotEmpty) {
      throw Exception("رقم الهوية مسجل بالفعل");
    }

    // 🔎 التحقق من رقم الجوال
    final mobileCheck = await _firestore
        .collection("users")
        .where("mobile", isEqualTo: mobile)
        .get();

    if (mobileCheck.docs.isNotEmpty) {
      throw Exception("رقم الجوال مسجل بالفعل");
    }

    // 🔎 لو طالب نتحقق من الرقم الأكاديمي
    if (userType == "student") {
      final uniCheck = await _firestore
          .collection("users")
          .where("universityId", isEqualTo: universityId)
          .get();

      if (uniCheck.docs.isNotEmpty) {
        throw Exception("الرقم الأكاديمي مسجل بالفعل");
      }
    }

    // 🔥 إنشاء الحساب
    UserCredential userCredential =
        await _auth.createUserWithEmailAndPassword(
      email: email,
      password: passwordController.text.trim(),
    );

    String uid = userCredential.user!.uid;

    await _firestore.collection("users").doc(uid).set({
      "uid": uid,
      "email": email,
      "phone": phone,
      "mobile": mobile,
      "userType": userType,
      "universityId": userType == "student" ? universityId : null,
      "createdAt": FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("تم إنشاء الحساب بنجاح",
            style: TextStyle(fontFamily: "Tajawal")),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
    );

  } on FirebaseAuthException catch (e) {

    String message = "حدث خطأ";

    if (e.code == 'email-already-in-use') {
      message = "البريد مستخدم بالفعل";
    } else if (e.code == 'weak-password') {
      message = "كلمة المرور ضعيفة";
    } else if (e.code == 'invalid-email') {
      message = "بريد غير صالح";
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(fontFamily: "Tajawal")),
        backgroundColor: Colors.red,
      ),
    );

  } catch (e) {

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.toString().replaceAll("Exception: ", ""),
            style: const TextStyle(fontFamily: "Tajawal")),
        backgroundColor: Colors.red,
      ),
    );
  }

  setState(() {
    isLoading = false;
  });
}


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
            "إنشاء حساب",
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

                  _userTypeSwitcher(),

                  const SizedBox(height: 30),

                  _buildValidatedField(
                    controller: emailController,
                    hint: "البريد الإلكتروني",
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    isValid: isEmailValid,
                    onChanged: (value) {
                      setState(() {
                        isEmailValid =
                            emailRegex.hasMatch(value);
                      });
                    },
                    validator: (value) {
                      if (!emailRegex.hasMatch(value ?? "")) {
                        return "يجب إدخال بريد صحيح مثل example@gmail.com";
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  if (userType == "student")
                    Column(
                      children: [
                        _buildNormalField(
                          controller:
                              universityIdController,
                          hint: "الرقم الأكاديمي",
                          icon:
                              Icons.school_outlined,
                          keyboardType:
                              TextInputType.number,
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),

                  _buildValidatedField(
                    controller: phoneController,
                    hint:
                        "رقم الهوية  ",
                    icon: Icons.numbers_rounded,
                    keyboardType:
                        TextInputType.phone,
                    isValid: isPhoneValid,
                    onChanged: (value) {
                      setState(() {
                        isPhoneValid =
                            phoneRegex.hasMatch(value);
                      });
                    },
                    validator: (value) {
                      if (!phoneRegex.hasMatch(value ?? "")) {
                        return "يجب أن يتكون من 8 الي 10 أرقام";
                      }
                      return null;
                    },
                  ),
const SizedBox(height: 18),



_buildNormalField(
  controller: mobileController,
  hint: "رقم الجوال",
  icon: Icons.phone_android_outlined,
  keyboardType: TextInputType.phone,
),


                  const SizedBox(height: 18),

                  TextFormField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    onChanged: (value) {
                      setState(() {
                        isPasswordValid =
                            passwordRegex
                                .hasMatch(value);
                      });
                    },
                    validator: (value) {
                      if (!passwordRegex
                          .hasMatch(value ?? "")) {
                        return "مثال صحيح: Aa1234@";
                      }
                      return null;
                    },
                    style: const TextStyle(
                        fontFamily: "Tajawal"),
                    decoration: InputDecoration(
                      prefixIcon:
                          const Icon(Icons.lock_outline),
                      hintText: "كلمة المرور",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(
                                16),
                        borderSide:
                            BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 35),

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
                                  24),
                        ),
                      ),
                      onPressed:
                          isLoading ? null : registerUser,
                      child: isLoading
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : const Text(
                              "تسجيل",
                              style: TextStyle(
                                fontFamily:
                                    "Tajawal",
                                fontSize: 18,
                                fontWeight:
                                    FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      const Text(
                        "لديك حساب بالفعل؟ ",
                        style: TextStyle(
                          fontFamily:
                              "Tajawal",
                          fontSize: 14,
                          color: Colors.black54,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const LoginScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          "تسجيل الدخول الآن",
                          style: TextStyle(
                            fontFamily:
                                "Tajawal",
                            fontSize: 14,
                            fontWeight:
                                FontWeight.bold,
                            color:
                                Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _userTypeSwitcher() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(child: _userTypeButton("طالب", "student")),
          Expanded(child: _userTypeButton("مشرف", "supervisor")),
        ],
      ),
    );
  }

  Widget _userTypeButton(String title, String value) {
    final isSelected = userType == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          userType = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
            vertical: 15),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1D4ED8)
              : Colors.transparent,
          borderRadius:
              BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontFamily: "Tajawal",
            fontWeight: FontWeight.bold,
            color: isSelected
                ? Colors.white
                : Colors.black54,
          ),
        ),
      ),
    );
  }

  Widget _buildValidatedField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required TextInputType keyboardType,
    required bool isValid,
    required Function(String) onChanged,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      validator: validator,
      style: const TextStyle(fontFamily: "Tajawal"),
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        suffixIcon: isValid
            ? const Icon(Icons.check_circle,
                color: Colors.green)
            : null,
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildNormalField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required TextInputType keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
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
          borderRadius:
              BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
