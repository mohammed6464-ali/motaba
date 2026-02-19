import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';


//motaba123@gmail.com
// Mm123456#
// Mm123456#


class StudentsListPage extends StatefulWidget {
  const StudentsListPage({super.key});
  @override
  State<StudentsListPage> createState() => _StudentsListPageState();
}

class _StudentsListPageState extends State<StudentsListPage> {

  final TextEditingController searchController = TextEditingController();

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> filteredStudents = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadStudentsFromFirebase();
  }

  // ================= LOAD REAL DATA FROM FIREBASE =================
  Future<void> _loadStudentsFromFirebase() async {

    final studentsSnap =
        await FirebaseFirestore.instance.collection("students").get();

    List<Map<String, dynamic>> temp = [];

    for (var doc in studentsSnap.docs) {

      final studentData = doc.data();

      final pointsSnap = await FirebaseFirestore.instance
          .collection("student_points")
          .where("studentDocId", isEqualTo: doc.id)
          .get();

      List<Map<String, dynamic>> violations = [];
      List<Map<String, dynamic>> rewards = [];

      int totalPoints = 100;

      for (var action in pointsSnap.docs) {

        final data = action.data();

        int points = data["points"] ?? 0;

        totalPoints += points;

        Map<String, dynamic> record = {
          "title": data["itemName"] ?? "",
          "points": points,
          "date": data["createdAt"] != null
              ? (data["createdAt"] as Timestamp)
                  .toDate()
                  .toString()
                  .substring(0, 10)
              : "",
          "supervisor": data["supervisorName"] ?? "",
        };

        if (data["type"] == "مخالفة") {
          violations.add(record);
        } else {
          rewards.add(record);
        }
      }

      temp.add({
        "name": studentData["name"] ?? "",
        "universityId": studentData["universityId"] ?? "",
        "points": totalPoints,
        "violations": violations,
        "rewards": rewards,
      });
    }

    setState(() {
      students = temp;
      filteredStudents = students;
      loading = false;
    });
  }

  // ================= EXPORT ALL STUDENTS PDF =================
  Future<void> _exportAllStudentsPDF() async {
  final pdf = pw.Document();

  final fontData =
      await rootBundle.load("assets/fonts/Tajawal-Regular.ttf");
  final ttf = pw.Font.ttf(fontData);

  for (var student in filteredStudents) {

    // 🔥 نجيب العمليات الحقيقية من فايربيز
    final actionsSnap = await FirebaseFirestore.instance
        .collection("student_points")
        .where("studentUniversityId", isEqualTo: student["universityId"])

        //.orderBy("createdAt", descending: true)
        .get();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 60),
        textDirection: pw.TextDirection.rtl,
        build: (context) => [

          pw.Text(
            "تقرير الطالب",
            style: pw.TextStyle(
              font: ttf,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 20),

          pw.Text("الاسم: ${student["name"]}",
              style: pw.TextStyle(font: ttf, fontSize: 12)),

          pw.Text("الرقم الأكاديمي: ${student["universityId"]}",
              style: pw.TextStyle(font: ttf, fontSize: 12)),

          pw.Text("الرصيد الحالي: ${student["points"]}",
              style: pw.TextStyle(
                  font: ttf,
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold)),

          pw.SizedBox(height: 25),

          pw.Text(
            "سجل المخالفات والمكافآت",
            style: pw.TextStyle(
              font: ttf,
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 10),

          pw.Table.fromTextArray(
            headerStyle: pw.TextStyle(
                font: ttf,
                fontSize: 11,
                fontWeight: pw.FontWeight.bold),
            cellStyle: pw.TextStyle(
                font: ttf,
                fontSize: 10),
            headers: [
              "النوع",
              "الإجراء",
              "القيمة",
              "أصدرها",
              "التاريخ"
            ],
            data: actionsSnap.docs.map((doc) {
              final data = doc.data();
              final date =
                  (data["createdAt"] as Timestamp).toDate();

              return [
                data["type"] ?? "",
                data["itemName"] ?? "",
                data["points"].toString(),
                data["supervisorName"] ?? "",
                "${date.year}-${date.month}-${date.day}"
              ];
            }).toList(),
          ),
        ],
      ),
    );
  }

  await Printing.layoutPdf(
    onLayout: (format) async => pdf.save(),
  );
}



  // ================= EXPORT SINGLE STUDENT PDF =================
  Future<void> _exportSingleStudentPDF(Map student) async {

  final pdf = pw.Document();

  final fontData =
      await rootBundle.load("assets/fonts/Tajawal-Regular.ttf");
  final ttf = pw.Font.ttf(fontData);

  final actionsSnap = await FirebaseFirestore.instance
      .collection("student_points")
      .where("studentUniversityId", isEqualTo: student["universityId"])

      //.orderBy("createdAt", descending: true)
      .get();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 60),
      textDirection: pw.TextDirection.rtl,
      build: (context) => [

        pw.Text(
          "تقرير الطالب التفصيلي",
          style: pw.TextStyle(
            font: ttf,
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
          ),
        ),

        pw.SizedBox(height: 20),

        pw.Text("الاسم: ${student["name"]}",
            style: pw.TextStyle(font: ttf, fontSize: 12)),

        pw.Text("الرقم الأكاديمي: ${student["universityId"]}",
            style: pw.TextStyle(font: ttf, fontSize: 12)),

        pw.Text("الرصيد الحالي: ${student["points"]}",
            style: pw.TextStyle(
              font: ttf,
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            )),

        pw.SizedBox(height: 25),

        pw.Text(
          "تفاصيل السجل",
          style: pw.TextStyle(
            font: ttf,
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
          ),
        ),

        pw.SizedBox(height: 10),

        pw.Table.fromTextArray(
          headerStyle: pw.TextStyle(
              font: ttf,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold),
          cellStyle: pw.TextStyle(
              font: ttf,
              fontSize: 10),
          headers: [
            "النوع",
            "الإجراء",
            "القيمة",
            "أصدرها",
            "التاريخ"
          ],
          data: actionsSnap.docs.map((doc) {
            final data = doc.data();
            final date =
                (data["createdAt"] as Timestamp).toDate();

            return [
              data["type"] ?? "",
              data["itemName"] ?? "",
              data["points"].toString(),
              data["supervisorName"] ?? "",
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

  // ================= SEARCH =================
  void filterSearch(String value) {
    setState(() {
      filteredStudents = students.where((student) {
        return student["name"].toString().contains(value) ||
               student["universityId"].toString().contains(value);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// 🔵 Top Controls
          Row(
            children: [

              /// 📤 Export All Button
              ElevatedButton.icon(
                onPressed: _exportAllStudentsPDF,
                icon: const Icon(Icons.download, color: Colors.white),
                label: const Text(
                  "تصدير تقرير الكل",
                  style: TextStyle(
                    fontFamily: "Tajawal",
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 22, vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(width: 20),

              Expanded(
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 6)
                    ],
                  ),
                  child: TextField(
                    controller: searchController,
                    onChanged: filterSearch,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      icon: Icon(Icons.search),
                      hintText:
                          "بحث باسم الطالب أو الرقم الأكاديمي",
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 30),

          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {

                      int crossAxisCount = 4;
                      if (constraints.maxWidth < 1300) crossAxisCount = 3;
                      if (constraints.maxWidth < 900) crossAxisCount = 2;
                      if (constraints.maxWidth < 600) crossAxisCount = 1;

                      return GridView.builder(
                        itemCount: filteredStudents.length,
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 25,
                          mainAxisSpacing: 25,
                          childAspectRatio: 1.4,
                        ),
                        itemBuilder: (context, index) {
                          final student = filteredStudents[index];
                          return _studentCard(student);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // ================= STUDENT CARD =================
  Widget _studentCard(Map student) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor:
                    const Color(0xFF1D4ED8).withOpacity(0.1),
                child: const Icon(Icons.person,
                    color: Color(0xFF1D4ED8)),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    student["name"],
                    style: const TextStyle(
                      fontFamily: "Tajawal",
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "رقم الأكاديمي: ${student["universityId"]}",
                    style: const TextStyle(
                        fontFamily: "Tajawal",
                        color: Colors.black54),
                  ),
                ],
              )
            ],
          ),

          const Spacer(),

          Text(
            "النقاط: ${student["points"]}",
            style: const TextStyle(
              fontFamily: "Tajawal",
              fontWeight: FontWeight.bold,
              color: Color(0xFF1D4ED8),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            "مخالفات: ${(student["violations"] as List).length} | مكافآت: ${(student["rewards"] as List).length}",
            style: const TextStyle(fontFamily: "Tajawal"),
          ),

          const SizedBox(height: 12),

          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () =>
                  _showDetails(context, student),
              icon:
                  const Icon(Icons.visibility_outlined,color: Color(0xFF1D4ED8)),
              label: const Text(
                "عرض التفاصيل",
                style: TextStyle(fontFamily: "Tajawal",color: Color(0xFF1D4ED8)),
              ),
            ),
          )
        ],
      ),
    );
  }

  // ================= DETAILS =================
  void _showDetails(BuildContext context, Map student) {

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(25),
          height:
              MediaQuery.of(context).size.height * 0.85,
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [

              Text(
                student["name"],
                style: const TextStyle(
                  fontFamily: "Tajawal",
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                "رقم الأكاديمي: ${student["universityId"]}",
                style: const TextStyle(
                    fontFamily: "Tajawal",
                    color: Colors.black54),
              ),

              const SizedBox(height: 10),

              Text(
                "الرصيد الحالي: ${student["points"]} نقطة",
                style: const TextStyle(
                  fontFamily: "Tajawal",
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1D4ED8),
                ),
              ),

              const Divider(height: 30),

              const Text("المخالفات",
                  style: TextStyle(
                      fontFamily: "Tajawal",
                      fontWeight:
                          FontWeight.bold)),

              const SizedBox(height: 10),

              Expanded(
                child: ListView(
                  children: [

                    ...(student["violations"] as List).map((v) {
                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.warning,
                            color: Colors.red,
                          ),
                          title: Text(
                            v["title"],
                            style: const TextStyle(
                                fontFamily:
                                    "Tajawal"),
                          ),
                          subtitle: Text(
                              "بواسطة: ${v["supervisor"]}\nالتاريخ: ${v["date"]}"),
                          trailing: Text(
                            "${v["points"]}",
                            style: const TextStyle(
                                color: Colors.red),
                          ),
                        ),
                      );
                    }),

                    const SizedBox(height: 20),

                    const Text("المكافآت",
                        style: TextStyle(
                            fontFamily:
                                "Tajawal",
                            fontWeight:
                                FontWeight.bold)),

                    const SizedBox(height: 10),

                    ...(student["rewards"] as List).map((r) {
                      return Card(
                        child: ListTile(
                          leading: const Icon(
                              Icons.card_giftcard,
                              color:
                                  Colors.green),
                          title: Text(r["title"],
                              style: const TextStyle(
                                  fontFamily:
                                      "Tajawal")),
                          subtitle: Text(
                              "بواسطة: ${r["supervisor"]}\nالتاريخ: ${r["date"]}"),
                          trailing: Text(
                            "+${r["points"]}",
                            style: const TextStyle(
                                color:
                                    Colors.green),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _exportSingleStudentPDF(student),
                  icon: const Icon(Icons.print,color: Colors.white,),
                  label: const Text(
                    "طباعة تقرير الطالب",
                    style: TextStyle(
                      fontFamily: "Tajawal",
                      fontWeight:
                          FontWeight.bold,
                          color: Colors.white
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF1D4ED8),
                    padding:
                        const EdgeInsets.symmetric(
                            vertical: 16),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                              14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
