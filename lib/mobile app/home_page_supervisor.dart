import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_motaba/mobile%20app/sign_in_page.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SupervisorHomePage extends StatefulWidget {
  const SupervisorHomePage({super.key});

  @override
  State<SupervisorHomePage> createState() => _SupervisorHomePageState();
}

class _SupervisorHomePageState extends State<SupervisorHomePage> {
  // ================= DATA =================
Map<String, int> violations = {};
Map<String, int> rewards = {};
List<Map<String, dynamic>> students = [];

String supervisorName = "";
String supervisorPhone = "";


 

  bool loadingSupervisor = true;
  bool loadingStudents = true;

  // ================= UI STATE =================

  String searchQuery = "";

  String selectedActionType = "مخالفة";
  String selectedItem = "";

  String selectedStudent = ""; // "Name - ID"

  int points = -10;

 @override
void initState() {
  super.initState();
  _loadSupervisor();
  _loadStudents();
  _loadViolations();
  _loadRewards();
}


  // ================= FIREBASE: LOAD SUPERVISOR =================
Future<void> _loadSupervisor() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1️⃣ نجيب بياناته من users
    final userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    if (!userDoc.exists) {
      setState(() {
        supervisorName = "";
        supervisorPhone = "";
        loadingSupervisor = false;
      });
      return;
    }

    final userData = userDoc.data()!;
    final phone = userData["phone"];

    // 2️⃣ نجيب المشرف من supervisors عن طريق الرقم
    final supervisorSnap = await FirebaseFirestore.instance
        .collection("supervisors")
        .where("id", isEqualTo: phone)
        .get();

    if (supervisorSnap.docs.isNotEmpty) {
      final data = supervisorSnap.docs.first.data();

      setState(() {
        supervisorName = data["name"];
        supervisorPhone = data["id"];
        loadingSupervisor = false;
      });
    } else {
      setState(() {
        supervisorName = "";
        supervisorPhone = phone;
        loadingSupervisor = false;
      });
    }
  } catch (e) {
    setState(() {
      loadingSupervisor = false;
    });
  }
}

Future<void> _loadStudents() async {

  setState(() {
    loadingStudents = true;
  });

  final studentsSnap =
      await FirebaseFirestore.instance.collection("students").get();

  List<Map<String, dynamic>> list = [];

  for (var doc in studentsSnap.docs) {

    final studentData = doc.data();

    // 🔥 نجيب كل العمليات الخاصة بالطالب
    final pointsSnap = await FirebaseFirestore.instance
        .collection("student_points")
        .where("studentDocId", isEqualTo: doc.id)
        .get();

    int violationsCount = 0;
    int rewardsCount = 0;
    int totalPoints = 100; // كل طالب يبدأ بـ 100 نقطة

    for (var action in pointsSnap.docs) {

      final data = action.data();
      int actionPoints = data["points"] ?? 0;

      totalPoints += actionPoints;

      if (data["type"] == "مخالفة") {
        violationsCount++;
      } else if (data["type"] == "مكافأة") {
        rewardsCount++;
      }
    }

    list.add({
      "idDoc": doc.id,
      "name": studentData["name"],
      "id": studentData["universityId"],
      "violations": violationsCount,
      "rewards": rewardsCount,
      "points": totalPoints,
    });
  }

  setState(() {
    students = list;

    if (students.isNotEmpty) {
      selectedStudent =
          "${students.first["name"]} - ${students.first["id"]}";
    }

    loadingStudents = false;
  });
}
Future<void> _loadViolations() async {

  final snap = await FirebaseFirestore.instance
      .collection("violations")
      .get();

  Map<String, int> map = {};

  for (var doc in snap.docs) {
    final data = doc.data();
    map[data["name"]] = data["points"];
  }

  setState(() {
    violations = map;
    if (violations.isNotEmpty) {
      selectedItem = violations.keys.first;
      points = violations[selectedItem]!;
    }
  });
}
Future<void> _loadRewards() async {

  final snap = await FirebaseFirestore.instance
      .collection("rewards")
      .get();

  Map<String, int> map = {};

  for (var doc in snap.docs) {
    final data = doc.data();
    map[data["name"]] = data["points"];
  }

  setState(() {
    rewards = map;
  });
}



  // ================= HELPERS =================

  List<String> get filteredStudents {
    if (students.isEmpty) return [];
    return students
        .where((student) =>
            student["name"].toString().toLowerCase().contains(searchQuery.toLowerCase()) ||
            student["id"].toString().toLowerCase().contains(searchQuery.toLowerCase()))
        .map((student) => "${student["name"]} - ${student["id"]}")
        .toList();
  }

  Map<String, dynamic> get selectedStudentData {
    if (students.isEmpty || selectedStudent.isEmpty) {
      return {
        "docId": "",
        "name": "",
        "id": "",
        "phone": "",
        "violations": 0,
        "rewards": 0,
        "points": 0,
      };
    }
    return students.firstWhere((student) =>
        "${student["name"]} - ${student["id"]}" == selectedStudent);
  }

  // ================= APPLY ACTION (VIOLATION/REWARD) =================
Future<void> _confirmAction() async {
  try {
    final student = selectedStudentData;

    final newPoints = student["points"] + points;

    final newViolations =
        selectedActionType == "مخالفة"
            ? student["violations"] + 1
            : student["violations"];

    final newRewards =
        selectedActionType == "مكافأة"
            ? student["rewards"] + 1
            : student["rewards"];

    final studentDocRef = FirebaseFirestore.instance
        .collection("students")
        .doc(student["idDoc"]);

    // تحديث النقاط الأساسية
    await studentDocRef.update({
      "points": newPoints,
      "violations": newViolations,
      "rewards": newRewards,
    });

    // تسجيل العملية في Collection عام
    await FirebaseFirestore.instance
        .collection("student_points")
        .add({
      "studentDocId": student["idDoc"],
      "studentName": student["name"],
      "studentUniversityId": student["id"],
      "supervisorName": supervisorName,
      "supervisorId": supervisorPhone,
      "type": selectedActionType,
      "itemName": selectedItem,
      "points": points,
      "createdAt": Timestamp.now(),
    });

    await _loadStudents();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          selectedActionType == "مخالفة"
              ? "تم تسجيل المخالفة بنجاح"
              : "تم تسجيل المكافأة بنجاح",
          style: const TextStyle(fontFamily: "Tajawal"),
        ),
        backgroundColor: selectedActionType == "مخالفة"
            ? const Color(0xFF1D4ED8)
            : Colors.green,
      ),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "حدث خطأ أثناء تنفيذ الإجراء",
          style: TextStyle(fontFamily: "Tajawal"),
        ),
        backgroundColor: Colors.red,
      ),
    );
  }
}


  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: WillPopScope(
        onWillPop: () async => false, // يمنع الرجوع بالسهم بعد الدخول
        child: Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            automaticallyImplyLeading: false, // يمنع السهم اللي بيرجع
            title: const Text(
              "لوحة المشرف",
              style: TextStyle(
                fontFamily: "Tajawal",
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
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

                _buildSupervisorCard(),

                const SizedBox(height: 20),

                _buildActionCard(),

                const SizedBox(height: 25),

                loadingStudents
                    ? const Center(child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: CircularProgressIndicator(),
                      ))
                    : (students.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 30),
                              child: Text(
                                "لا يوجد طلاب مسجلين حالياً",
                                style: TextStyle(fontFamily: "Tajawal"),
                              ),
                            ),
                          )
                        : _buildStudentStatisticsCard()),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================= SUPERVISOR CARD =================

  Widget _buildSupervisorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF2D6CDF), Color(0xFF1D4ED8)],
        ),
      ),
      child: loadingSupervisor
          ? const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "جاري تحميل بيانات المشرف...",
                  style: TextStyle(
                    fontFamily: "Tajawal",
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 10),
                LinearProgressIndicator(
                  backgroundColor: Colors.white24,
                  color: Colors.white,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supervisorName,
                  style: const TextStyle(
                    fontFamily: "Tajawal",
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "الرقم الشخصي: $supervisorPhone",
                  style: const TextStyle(
                    fontFamily: "Tajawal",
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
    );
  }

  // ================= ACTION CARD =================

  Widget _buildActionCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "إضافة إجراء للطالب",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),

          _buildDropdown(
            value: selectedActionType,
            items: const ["مخالفة", "مكافأة"],
            onChanged: (value) {
              setState(() {
                selectedActionType = value!;
                if (selectedActionType == "مخالفة") {
                  selectedItem = violations.keys.first;
                  points = violations[selectedItem]!;
                } else {
                  selectedItem = rewards.keys.first;
                  points = rewards[selectedItem]!;
                }
              });
            },
          ),

          const SizedBox(height: 14),

          _buildDropdown(
            value: selectedItem,
            items: selectedActionType == "مخالفة"
                ? violations.keys.toList()
                : rewards.keys.toList(),
            onChanged: (value) {
              setState(() {
                selectedItem = value!;
                points = selectedActionType == "مخالفة"
                    ? violations[selectedItem]!
                    : rewards[selectedItem]!;
              });
            },
          ),

          const SizedBox(height: 14),

          // 🔎 SEARCH FIELD
          TextField(
            decoration: const InputDecoration(
              hintText: "ابحث باسم الطالب أو الرقم",
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) {
              setState(() {
                searchQuery = value;
                // لو القيمة المختارة لم تعد موجودة بعد التصفية نرجع لأول عنصر
                final list = filteredStudents;
                if (list.isNotEmpty && !list.contains(selectedStudent)) {
                  selectedStudent = list.first;
                }
              });
            },
          ),

          const SizedBox(height: 12),

          _buildDropdown(
            value: (filteredStudents.isNotEmpty && filteredStudents.contains(selectedStudent))
                ? selectedStudent
                : (filteredStudents.isNotEmpty ? filteredStudents.first : ""),
            items: filteredStudents,
            onChanged: (value) {
              setState(() {
                selectedStudent = value!;
              });
            },
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              const Text(
                "عدد النقاط:",
                style: TextStyle(fontFamily: "Tajawal"),
              ),
              const SizedBox(width: 8),
              Text(
                points.toString(),
                style: TextStyle(
                  fontFamily: "Tajawal",
                  fontWeight: FontWeight.bold,
                  color: points < 0 ? Colors.red : Colors.green,
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: selectedActionType == "مخالفة"
                    ? const Color(0xFF1D4ED8)
                    : Colors.green,
              ),
              onPressed: _confirmAction,
              child: const Text(
                "تأكيد الإجراء",
                style: TextStyle(
                  fontFamily: "Tajawal",
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= STUDENT STATISTICS =================

  Widget _buildStudentStatisticsCard() {
    final student = selectedStudentData;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "إحصائيات الطالب",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          Text(
            student["name"].toString(),
            style: const TextStyle(
              fontFamily: "Tajawal",
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            "الرقم الأكاديمي: ${student["id"]}",
            style: const TextStyle(
              fontFamily: "Tajawal",
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 20),

          /// 📊 الثلاث خانات بالعرض
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildWhiteStatBox(
                title: "المخالفات",
                value: student["violations"],
                color: Colors.red,
              ),
              _buildWhiteStatBox(
                title: "المكافآت",
                value: student["rewards"],
                color: Colors.green,
              ),
              _buildWhiteStatBox(
                title: "النقاط",
                value: student["points"],
                color: Colors.amber.shade800,
              ),
            ],
          ),

          const SizedBox(height: 25),

          /// 📄 زرار PDF (أزرق + نص أبيض)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () async {

  final student = selectedStudentData;

  final pdf = pw.Document();

  final fontData =
      await rootBundle.load("assets/fonts/Tajawal-Regular.ttf");
  final ttf = pw.Font.ttf(fontData);

  // 🔥 نجيب كل العمليات الخاصة بالطالب
  final actionsSnap = await FirebaseFirestore.instance
      .collection("student_points")
      .where("studentDocId", isEqualTo: student["idDoc"])
      //.orderBy("createdAt", descending: true)
      .get();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      
      textDirection: pw.TextDirection.rtl,
      build: (context) => [

        pw.Text(
          "تقرير الطالب التفصيلي",
          style: pw.TextStyle(
            font: ttf,
            fontSize: 22,
            fontWeight: pw.FontWeight.bold,
          ),
        ),

        pw.SizedBox(height: 20),

        pw.Text("الاسم: ${student["name"]}",
            style: pw.TextStyle(font: ttf)),

        pw.Text("الرقم الأكاديمي: ${student["id"]}",
            style: pw.TextStyle(font: ttf)),

        pw.Text("إجمالي النقاط الحالية: ${student["points"]}",
            style: pw.TextStyle(
              font: ttf,
              fontWeight: pw.FontWeight.bold,
            )),

        pw.SizedBox(height: 25),

        pw.Text(
          "سجل المخالفات والمكافآت:",
          style: pw.TextStyle(
            font: ttf,
            fontWeight: pw.FontWeight.bold,
          ),
        ),

        pw.SizedBox(height: 10),

        pw.Table.fromTextArray(
          cellAlignment: pw.Alignment.centerRight,
          headerStyle: pw.TextStyle(
              font: ttf,
              fontWeight: pw.FontWeight.bold),
          cellStyle: pw.TextStyle(font: ttf),
          headers: [
             "النوع",
            "اسم الإجراء",
            "القيمة",
            "أصدرها",
            "التاريخ"
          ],
          data: actionsSnap.docs.map((doc) {
            final data = doc.data();
            final date =
                (data["createdAt"] as Timestamp)
                    .toDate();

            return [
              data["type"],
              data["itemName"],
              data["points"].toString(),
              data["supervisorName"],
              "${date.year}-${date.month}-${date.day}"
            ];
          }).toList(),
        ),
      ],
    ),
  );

  await Printing.layoutPdf(
    onLayout: (format) async => pdf.save(),
  );
}
,

              icon: const Icon(Icons.picture_as_pdf),
              label: const Text(
                "تصدير تقرير PDF",
                style: TextStyle(
                  fontFamily: "Tajawal",
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhiteStatBox({
    required String title,
    required dynamic value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FB),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: TextStyle(
                fontFamily: "Tajawal",
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontFamily: "Tajawal",
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= DROPDOWN =================

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: (items.contains(value)) ? value : (items.isNotEmpty ? items.first : null),
          isExpanded: true,
          items: items
              .map((item) => DropdownMenuItem(
                    value: item,
                    child: Text(
                      item,
                      style: const TextStyle(fontFamily: "Tajawal"),
                    ),
                  ))
              .toList(),
          onChanged: items.isEmpty ? null : onChanged,
        ),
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
