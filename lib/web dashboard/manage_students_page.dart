// ignore_for_file: unused_import, unused_element

import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' hide Border;

class ManageStudentsPage extends StatefulWidget {
  const ManageStudentsPage({super.key});

  @override
  State<ManageStudentsPage> createState() =>
      _ManageStudentsPageState();
}

class _ManageStudentsPageState
    extends State<ManageStudentsPage> {

  final TextEditingController nameController =
      TextEditingController();
  final TextEditingController universityIdController =
      TextEditingController();
  final TextEditingController levelController =
      TextEditingController();
  final TextEditingController phoneController =
      TextEditingController();
  final TextEditingController searchController =
      TextEditingController();

  String searchQuery = "";

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  String? editingDocId;

  // ================= SAVE STUDENT =================

  Future<void> saveStudent() async {
    if (nameController.text.isEmpty ||
        universityIdController.text.isEmpty ||
        levelController.text.isEmpty ||
        phoneController.text.isEmpty) return;

    if (editingDocId == null) {
      await _firestore.collection("students").add({
        "name": nameController.text.trim(),
        "universityId":
            universityIdController.text.trim(),
        "level": levelController.text.trim(),
        "phone": phoneController.text.trim(),
        "createdAt": Timestamp.now(),
      });
    } else {
      await _firestore
          .collection("students")
          .doc(editingDocId)
          .update({
        "name": nameController.text.trim(),
        "universityId":
            universityIdController.text.trim(),
        "level": levelController.text.trim(),
        "phone": phoneController.text.trim(),
      });

      editingDocId = null;
    }

    clearFields();
  }

  // ================= IMPORT EXCEL =================

 Future<void> _pickStudentsExcelFile() async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      withData: true,
    );

    if (result == null) return;

    final file = result.files.first;

    if (file.bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "فشل قراءة ملف Excel",
            style: TextStyle(fontFamily: 'Tajawal'),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _processStudentsExcel(file.bytes!);

  } catch (e) {
    print("خطأ في الاستيراد: $e");

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "حدث خطأ أثناء الاستيراد",
          style: TextStyle(fontFamily: 'Tajawal'),
        ),
        backgroundColor: Colors.red,
      ),
    );
  }
}


  void _processStudentsExcel(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);

    final List<Map<String, String>> importedStudents = [];

    for (final table in excel.tables.keys) {
      final rows = excel.tables[table]!.rows;

      for (int i = 1; i < rows.length; i++) {
        final r = rows[i];

        importedStudents.add({
          "name": r[0]?.value?.toString() ?? '',
          "universityId": r[1]?.value?.toString() ?? '',
          "level": r[2]?.value?.toString() ?? '',
          "phone": r[3]?.value?.toString() ?? '',
        });
      }
    }

    if (importedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "الملف فارغ أو غير صالح",
            style: TextStyle(fontFamily: 'Tajawal'),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _confirmStudentsImport(importedStudents);
  }

  void _confirmStudentsImport(
      List<Map<String, String>> students) {
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text(
            "تأكيد حفظ الطلاب",
            style: TextStyle(fontFamily: 'Tajawal'),
          ),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "عدد الطلاب: ${students.length}",
                  style: const TextStyle(fontFamily: 'Tajawal'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    itemCount: students.length,
                    itemBuilder: (context, i) {
                      final s = students[i];
                      return ListTile(
                        title: Text(s["name"]!),
                        subtitle: Text(
                          "${s["universityId"]} | ${s["level"]}",
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "إلغاء",
                style: TextStyle(fontFamily: 'Tajawal'),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                await _saveImportedStudents(students);
                Navigator.pop(context);
              },
              child: const Text(
                "حفظ",
                style: TextStyle(fontFamily: 'Tajawal'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveImportedStudents(
      List<Map<String, String>> students) async {

    final batch = _firestore.batch();

    for (final s in students) {
      final doc =
          _firestore.collection("students").doc();

      batch.set(doc, {
        ...s,
        "createdAt": Timestamp.now(),
      });
    }

    await batch.commit();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "تم استيراد الطلاب بنجاح",
          style: TextStyle(fontFamily: 'Tajawal'),
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  // ================= EDIT =================

  void editStudent(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    nameController.text = data["name"];
    universityIdController.text =
        data["universityId"];
    levelController.text = data["level"];
    phoneController.text = data["phone"];

    editingDocId = doc.id;
  }

  Future<void> deleteStudent(String docId) async {
    await _firestore
        .collection("students")
        .doc(docId)
        .delete();
  }

  void clearFields() {
    nameController.clear();
    universityIdController.clear();
    levelController.clear();
    phoneController.clear();
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [

          const Text(
            "إدارة الطلاب",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 25),

          // 🟦 كارت إضافة طالب
          Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10)
              ],
            ),
            child: Column(
              children: [

                Row(
                  children: [
                    Expanded(
                      child: buildField(
                          nameController,
                          "اسم الطالب"),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: buildField(
                          universityIdController,
                          "الرقم الأكاديمي"),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                Row(
                  children: [
                    Expanded(
                      child: buildField(
                          levelController,
                          "المستوى"),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: buildField(
                          phoneController,
                          "رقم الجوال"),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: saveStudent,
                    icon: const Icon(Icons.person_add,
                        color: Colors.white),
                    label: Text(
                      editingDocId == null
                          ? "إضافة طالب"
                          : "تحديث الطالب",
                      style: const TextStyle(
                          fontFamily:
                              "Tajawal",
                          color:
                              Colors.white),
                    ),
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(
                              0xFF1D4ED8),
                      padding:
                          const EdgeInsets
                                  .symmetric(
                              vertical: 16),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // زرار استيراد Excel
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(
                          Icons.upload_file,
                          color: Colors.white),
                      label: const Text(
                        "استيراد Excel",
                        style: TextStyle(
                            fontFamily:
                                'Tajawal',
                            color:
                                Colors.white),
                      ),
                      style:
                          ElevatedButton
                              .styleFrom(
                        backgroundColor:
                            const Color(
                                0xFF1D4ED8),
                      ),
                      onPressed:
                          _pickStudentsExcelFile,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          // 📋 قائمة الطلاب
          Expanded(
            child: StreamBuilder<
                QuerySnapshot>(
              stream: _firestore
                  .collection("students")
                  .orderBy("createdAt",
                      descending: true)
                  .snapshots(),
              builder:
                  (context, snapshot) {

                if (!snapshot.hasData) {
                  return const Center(
                      child:
                          CircularProgressIndicator());
                }

                final docs =
                    snapshot.data!.docs;

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder:
                      (context, index) {

                    final doc = docs[index];
                    final data =
                        doc.data()
                            as Map<String,
                                dynamic>;

                    return Container(
                      margin:
                          const EdgeInsets
                                  .only(
                              bottom: 15),
                      padding:
                          const EdgeInsets
                              .all(20),
                      decoration:
                          BoxDecoration(
                        color:
                            Colors.white,
                        borderRadius:
                            BorderRadius
                                .circular(
                                    18),
                        boxShadow: const [
                          BoxShadow(
                              color: Colors
                                  .black12,
                              blurRadius:
                                  8)
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment
                                .spaceBetween,
                        children: [

                          Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                data["name"],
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
                                "رقم: ${data["universityId"]} | مستوى: ${data["level"]}",
                                style:
                                    const TextStyle(
                                  fontFamily:
                                      "Tajawal",
                                  color:
                                      Colors.black54,
                                ),
                              ),
                              Text(
                                "جوال: ${data["phone"]}",
                                style:
                                    const TextStyle(
                                  fontFamily:
                                      "Tajawal",
                                  color:
                                      Colors.black54,
                                ),
                              ),
                            ],
                          ),

                          Row(
                            children: [
                              IconButton(
                                icon:
                                    const Icon(
                                        Icons.edit,
                                        color: Colors
                                            .orange),
                                onPressed: () =>
                                    editStudent(
                                        doc),
                              ),
                              IconButton(
                                icon:
                                    const Icon(
                                        Icons.delete,
                                        color: Colors
                                            .red),
                                onPressed: () =>
                                    deleteStudent(
                                        doc.id),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildField(
      TextEditingController controller,
      String hint) {
    return TextField(
      controller: controller,
      style:
          const TextStyle(fontFamily: "Tajawal"),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor:
            const Color(0xFFF3F6FB),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide:
              BorderSide.none,
        ),
      ),
    );
  }
}
