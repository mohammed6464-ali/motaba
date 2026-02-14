// ignore_for_file: unused_import

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';

class ManageSupervisorsPage extends StatefulWidget {
  const ManageSupervisorsPage({super.key});

  @override
  State<ManageSupervisorsPage> createState() =>
      _ManageSupervisorsPageState();
}

class _ManageSupervisorsPageState
    extends State<ManageSupervisorsPage> {

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final TextEditingController nameController =
      TextEditingController();
  final TextEditingController idController =
      TextEditingController();
  final TextEditingController searchController =
      TextEditingController();

  String? editingDocId;

  /// 🔥 حفظ مشرف
  Future<void> saveSupervisor() async {
    if (nameController.text.isEmpty ||
        idController.text.isEmpty) return;

    try {
      if (editingDocId == null) {
        await _firestore
            .collection("supervisors")
            .add({
          "name": nameController.text.trim(),
          "id": idController.text.trim(),
          "createdAt":
              FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore
            .collection("supervisors")
            .doc(editingDocId)
            .update({
          "name": nameController.text.trim(),
          "id": idController.text.trim(),
        });

        editingDocId = null;
      }

      clearFields();
    } catch (e) {
      print("Error: $e");
    }
  }

  void clearFields() {
    nameController.clear();
    idController.clear();
  }

  // ================= IMPORT EXCEL =================

  Future<void> _pickSupervisorsExcelFile() async {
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

    _processSupervisorsExcel(file.bytes!);
  }

  void _processSupervisorsExcel(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);

    final List<Map<String, dynamic>> importedSupervisors = [];

    for (final table in excel.tables.keys) {
      final rows = excel.tables[table]!.rows;

      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];

        importedSupervisors.add({
          "name": row[0]?.value?.toString() ?? "",
          "id": row[1]?.value?.toString() ?? "",
        });
      }
    }

    if (importedSupervisors.isEmpty) {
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

    _confirmImport(importedSupervisors);
  }

  void _confirmImport(List<Map<String, dynamic>> supervisors) {
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text(
            "تأكيد استيراد المشرفين",
            style: TextStyle(fontFamily: 'Tajawal'),
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "عدد المشرفين: ${supervisors.length}",
                  style: const TextStyle(fontFamily: 'Tajawal'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    itemCount: supervisors.length,
                    itemBuilder: (context, i) {
                      final s = supervisors[i];
                      return ListTile(
                        title: Text(s["name"]),
                        subtitle: Text("رقم: ${s["id"]}"),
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
                await _saveImportedSupervisors(supervisors);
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

  Future<void> _saveImportedSupervisors(
      List<Map<String, dynamic>> supervisors) async {
    final batch = _firestore.batch();

    for (final s in supervisors) {
      final doc = _firestore.collection("supervisors").doc();
      batch.set(doc, {
        ...s,
        "createdAt": FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "تم استيراد المشرفين بنجاح",
          style: TextStyle(fontFamily: 'Tajawal'),
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [

          const Text(
            "إدارة المشرفين",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 25),

          /// 🔵 كارت إضافة مشرف
          Container(
            padding:
                const EdgeInsets.all(25),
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
                          "اسم المشرف"),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: buildField(
                          idController,
                          "الرقم الشخصي"),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: saveSupervisor,
                        icon: const Icon(
                          Icons.person_add,
                          color: Colors.white,
                        ),
                        label: Text(
                          editingDocId == null
                              ? "إضافة مشرف"
                              : "تحديث المشرف",
                          style: const TextStyle(
                            fontFamily: "Tajawal",
                            color: Colors.white,
                          ),
                        ),
                        style:
                            ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF1D4ED8),
                          padding:
                              const EdgeInsets.symmetric(
                                  vertical: 16),
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed:
                            _pickSupervisorsExcelFile,
                        icon: const Icon(
                            Icons.upload_file,
                            color: Colors.white),
                        label: const Text(
                          "استيراد Excel",
                          style: TextStyle(
                            fontFamily: "Tajawal",
                            color: Colors.white,
                          ),
                        ),
                        style:
                            ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF2F5D5D),
                          padding:
                              const EdgeInsets.symmetric(
                                  vertical: 16),
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          /// 🔥 قائمة المشرفين مباشرة من Firestore
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection("supervisors")
                  .orderBy("createdAt",
                      descending: true)
                  .snapshots(),
              builder:
                  (context, snapshot) {

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child:
                        CircularProgressIndicator(),
                  );
                }

                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "لا يوجد مشرفين حالياً",
                      style: TextStyle(
                          fontFamily:
                              "Tajawal"),
                    ),
                  );
                }

                final supervisors =
                    snapshot.data!.docs;

                return ListView.builder(
                  itemCount:
                      supervisors.length,
                  itemBuilder:
                      (context, index) {

                    final doc =
                        supervisors[index];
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
                                data["name"] ??
                                    "",
                                style:
                                    const TextStyle(
                                  fontFamily:
                                      "Tajawal",
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                              const SizedBox(
                                  height: 5),
                              Text(
                                "رقم: ${data["id"] ?? ""}",
                                style:
                                    const TextStyle(
                                  fontFamily:
                                      "Tajawal",
                                  color:
                                      Colors
                                          .black54,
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
                                      .orange,
                                ),
                                onPressed: () {
                                  nameController
                                          .text =
                                      data["name"];
                                  idController
                                          .text =
                                      data["id"];
                                  editingDocId =
                                      doc.id;
                                },
                              ),

                              IconButton(
                                icon:
                                    const Icon(
                                  Icons.delete,
                                  color:
                                      Colors.red,
                                ),
                                onPressed:
                                    () async {
                                  await _firestore
                                      .collection(
                                          "supervisors")
                                      .doc(
                                          doc.id)
                                      .delete();
                                },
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
        hintStyle:
            const TextStyle(
                fontFamily:
                    "Tajawal"),
        filled: true,
        fillColor:
            const Color(0xFFF3F6FB),
        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
                  14),
          borderSide:
              BorderSide.none,
        ),
      ),
    );
  }
}
