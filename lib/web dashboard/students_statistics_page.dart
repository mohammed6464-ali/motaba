import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

class StudentsStatisticsPage extends StatefulWidget {
  const StudentsStatisticsPage({super.key});

  @override
  State<StudentsStatisticsPage> createState() =>
      _StudentsStatisticsPageState();
}

class _StudentsStatisticsPageState
    extends State<StudentsStatisticsPage> {

  List<Map<String, dynamic>> students = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadRealData();
  }

  // ================= LOAD REAL DATA =================
  Future<void> _loadRealData() async {

    final studentsSnap =
        await FirebaseFirestore.instance.collection("students").get();

    List<Map<String, dynamic>> temp = [];

    for (var doc in studentsSnap.docs) {

      final studentData = doc.data();

      final actionsSnap = await FirebaseFirestore.instance
          .collection("student_points")
          .where("studentDocId", isEqualTo: doc.id)
          .get();

      int totalPoints = 100;
      int rewards = 0;
      int violations = 0;

      for (var action in actionsSnap.docs) {

        final data = action.data();
        int pts = data["points"] ?? 0;
        totalPoints += pts;

        if (data["type"] == "مخالفة") {
          violations++;
        } else {
          rewards++;
        }
      }

      temp.add({
        "name": studentData["name"] ?? "",
        "id": studentData["universityId"] ?? "",
        "points": totalPoints,
        "rewards": rewards,
        "violations": violations,
      });
    }

    setState(() {
      students = temp;
      loading = false;
    });
  }

  // ================= SORT FUNCTION =================
  List<Map<String, dynamic>> _sortBy(String key, {bool desc = true}) {
    final sorted = List<Map<String, dynamic>>.from(students);
    sorted.sort((a, b) =>
        desc ? b[key].compareTo(a[key]) : a[key].compareTo(b[key]));
    return sorted.take(10).toList();
  }

  // ================= EXPORT EXCEL =================
  Future<void> _exportExcel() async {

    var excel = Excel.createExcel();
    Sheet sheet = excel['Students Report'];

    // Header Row
    sheet.appendRow([
      'الاسم',
      'الرقم الأكاديمي',
      'النقاط',
      'عدد المكافآت',
      'عدد المخالفات',
    ]);

    // Data Rows
    for (var student in students) {
      sheet.appendRow([
        student["name"],
        student["id"],
        student["points"],
        student["rewards"],
        student["violations"],
      ]);
    }

    final directory = await getApplicationDocumentsDirectory();
    final filePath = "${directory.path}/Students_Report.xlsx";

    final fileBytes = excel.save();
    File(filePath)
      ..createSync(recursive: true)
      ..writeAsBytesSync(fileBytes!);

    OpenFile.open(filePath);
  }

  @override
  Widget build(BuildContext context) {

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FB),
        body: Padding(
          padding: const EdgeInsets.all(30),
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "تصنيفات الطلاب",
                          style: TextStyle(
                            fontFamily: "Tajawal",
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                       /* ElevatedButton.icon(
                          onPressed: _exportExcel,
                          icon: const Icon(Icons.download,
                              color: Colors.white),
                          label: const Text(
                            "تصدير تقرير",
                            style: TextStyle(
                                fontFamily: "Tajawal",
                                color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF1D4ED8),
                          ),
                        )*/
                      ],
                    ),

                    const SizedBox(height: 30),

                    Expanded(
                      child: GridView(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 25,
                          mainAxisSpacing: 25,
                          childAspectRatio: 1.3,
                        ),
                        children: [
                          _rankingCard(
                              "🏆 أعلى 10 طلاب في النقاط",
                              _sortBy("points"),
                              "points",
                              Colors.blue),

                          _rankingCard(
                              "⬇️ أقل 10 طلاب في النقاط",
                              _sortBy("points", desc: false),
                              "points",
                              Colors.red),

                          _rankingCard(
                              "🎖️ أكثر 10 طلاب حصولاً على مكافآت",
                              _sortBy("rewards"),
                              "rewards",
                              Colors.green),

                          _rankingCard(
                              "⚠️ أكثر 10 طلاب حصولاً على مخالفات",
                              _sortBy("violations"),
                              "violations",
                              Colors.orange),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _rankingCard(String title,
      List<Map<String, dynamic>> data,
      String key,
      Color color) {

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [

          Text(
            title,
            style: const TextStyle(
              fontFamily: "Tajawal",
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          Expanded(
            child: ListView.builder(
              itemCount: data.length,
              itemBuilder:
                  (context, index) {

                final student = data[index];

                return Container(
                  margin:
                      const EdgeInsets.symmetric(
                          vertical: 6),
                  padding:
                      const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color
                        .withOpacity(0.08),
                    borderRadius:
                        BorderRadius.circular(
                            12),
                  ),
                  child: Row(
                    children: [

                      CircleAvatar(
                        radius: 16,
                        backgroundColor:
                            color,
                        child: Text(
                          "${index + 1}",
                          style:
                              const TextStyle(
                                  color:
                                      Colors.white,
                                  fontSize: 12),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              student["name"],
                              style:
                                  const TextStyle(
                                fontFamily:
                                    "Tajawal",
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                            Text(
                              "رقم الأكاديمي: ${student["id"]}",
                              style:
                                  const TextStyle(
                                fontFamily:
                                    "Tajawal",
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Text(
                        "${student[key]}",
                        style: TextStyle(
                          fontFamily:
                              "Tajawal",
                          fontWeight:
                              FontWeight.bold,
                          color: color,
                          fontSize: 16,
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}
