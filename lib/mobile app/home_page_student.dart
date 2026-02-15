import 'package:flutter/material.dart';
import 'package:flutter_application_motaba/mobile app/sign_in_page.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {

  String studentName = "";
  String universityId = "";

  int totalViolations = 0;
  int totalRewards = 0;
  int totalPoints = 100;

  List<Map<String, dynamic>> history = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadStudentData();
  }

  Future<void> _loadStudentData() async {
    try {

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();

      final universityIdValue = userDoc["universityId"];

      final studentSnap = await FirebaseFirestore.instance
          .collection("students")
          .where("universityId", isEqualTo: universityIdValue)
          .get();

      if (studentSnap.docs.isEmpty) {
        setState(() => loading = false);
        return;
      }

      final studentDocId = studentSnap.docs.first.id;
      final studentData = studentSnap.docs.first.data();

      final actionsSnap = await FirebaseFirestore.instance
          .collection("student_points")
          .where("studentDocId", isEqualTo: studentDocId)
          .orderBy("createdAt", descending: true)
          .get();

      int violations = 0;
      int rewards = 0;
      int pointsSum = 0;

      List<Map<String, dynamic>> actionsList = [];

      for (var doc in actionsSnap.docs) {
        final data = doc.data();

        if (data["type"] == "مخالفة") {
          violations++;
        } else {
          rewards++;
        }

        pointsSum += data["points"] as int;

        actionsList.add(data);
      }

      setState(() {
        studentName = studentData["name"];
        universityId = studentData["universityId"];
        totalViolations = violations;
        totalRewards = rewards;
        totalPoints = 100 + pointsSum;
        history = actionsList;
        loading = false;
      });

    } catch (e) {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {

    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    double percent = totalPoints / 100;
    if (percent > 1) percent = 1;
    if (percent < 0) percent = 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),

        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            "متابعة",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: Colors.black),
              onPressed: () => _showSettings(context),
            ),
          ],
        ),

        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const SizedBox(height: 10),

              _buildProfileCard(),

              const SizedBox(height: 18),

              _buildPointsCard(percent, totalPoints.toDouble()),

              const SizedBox(height: 20),

              const Text(
                "الإحصائيات",
                style: TextStyle(
                  fontFamily: "Tajawal",
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              _buildStatsRow(),

              const SizedBox(height: 25),

              const Text(
                "آخر النشاطات",
                style: TextStyle(
                  fontFamily: "Tajawal",
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              ...history.map((item) {

                final isNegative = item["points"] < 0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildHistoryCard(
                    title: item["itemName"],
                    points: "${item["points"]} نقطة",
                    date: item["createdAt"]
                        .toDate()
                        .toString()
                        .substring(0, 10),
                    isNegative: isNegative,
                  ),
                );
              }).toList(),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF2D6CDF), Color(0xFF1D4ED8)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(studentName,
              style: const TextStyle(
                fontFamily: "Tajawal",
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              )),
          const SizedBox(height: 10),
          Text("الرقم الأكاديمي: $universityId",
              style: const TextStyle(
                fontFamily: "Tajawal",
                fontSize: 15,
                color: Colors.white70,
              )),
        ],
      ),
    );
  }

  Widget _buildPointsCard(double percent, double points) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [

          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("الرصيد الحالي",
                  style: TextStyle(fontFamily: "Tajawal", fontSize: 16)),
              SizedBox(height: 8),
              Text("تقييم الأداء العام",
                  style: TextStyle(
                      fontFamily: "Tajawal",
                      color: Colors.grey,
                      fontSize: 13)),
            ],
          ),

          CircularPercentIndicator(
            radius: 55,
            lineWidth: 10,
            animation: true,
            percent: percent,
            circularStrokeCap: CircularStrokeCap.round,
            progressColor: const Color(0xFF1D4ED8),
            backgroundColor: Colors.grey.shade200,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(points.toStringAsFixed(0),
                    style: const TextStyle(
                        fontFamily: "Tajawal",
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
                const Text("نقطة"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(child: _statItem(totalViolations.toString(), "المخالفات", Colors.red)),
        const SizedBox(width: 8),
        Expanded(child: _statItem(totalRewards.toString(), "المكافآت", Colors.green)),
        const SizedBox(width: 8),
        Expanded(child: _statItem(totalPoints.toString(), "الرصيد", Colors.blue)),
      ],
    );
  }

  Widget _statItem(String value, String title, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontFamily: "Tajawal",
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color)),
          const SizedBox(height: 6),
          Text(title,
              style: const TextStyle(fontFamily: "Tajawal", fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildHistoryCard({
    required String title,
    required String points,
    required String date,
    required bool isNegative,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 50,
            decoration: BoxDecoration(
              color: isNegative ? Colors.red : Colors.green,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontFamily: "Tajawal",
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(date,
                    style: const TextStyle(
                        fontFamily: "Tajawal",
                        fontSize: 12,
                        color: Colors.grey)),
              ],
            ),
          ),
          Text(points,
              style: TextStyle(
                  fontFamily: "Tajawal",
                  color: isNegative ? Colors.red : Colors.green,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
  // ================= SETTINGS =================
void _showSettings(BuildContext context) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            // 🔐 تغيير كلمة المرور
            ListTile(
              leading: const Icon(Icons.lock_reset, color: Color(0xFF1D4ED8)),
              title: const Text(
                "تغيير كلمة المرور",
                style: TextStyle(fontFamily: "Tajawal"),
              ),
              onTap: () {
                Navigator.pop(context);
                _showResetPasswordDialog(context);
              },
            ),

            const Divider(),

            // 🚪 تسجيل خروج
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                "تسجيل الخروج",
                style: TextStyle(fontFamily: "Tajawal"),
              ),
              onTap: () async {
                await FirebaseAuth.instance.signOut();

                if (!mounted) return;

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
      );
    },
  );
}
void _showResetPasswordDialog(BuildContext context) {

  final emailController = TextEditingController();

  showDialog(
    context: context,
    builder: (_) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          "تغيير كلمة المرور",
          style: TextStyle(fontFamily: "Tajawal"),
        ),
        content: TextField(
          controller: emailController,
          decoration: const InputDecoration(
            hintText: "أدخل بريدك الإلكتروني",
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        actions: [

          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "إلغاء",
              style: TextStyle(fontFamily: "Tajawal"),
            ),
          ),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
            ),
            onPressed: () async {

              final email = emailController.text.trim();

              if (email.isEmpty) return;

              try {
                await FirebaseAuth.instance
                    .sendPasswordResetEmail(email: email);

                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      "تم إرسال رابط تغيير كلمة المرور إلى بريدك الإلكتروني",
                      style: TextStyle(fontFamily: "Tajawal"),
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      "حدث خطأ أثناء إرسال الرابط",
                      style: TextStyle(fontFamily: "Tajawal"),
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              "إرسال الرابط",
              style: TextStyle(
                fontFamily: "Tajawal",
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    },
  );
}
}
