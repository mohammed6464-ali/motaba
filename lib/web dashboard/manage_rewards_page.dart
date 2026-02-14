import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageRewardsPage extends StatefulWidget {
  const ManageRewardsPage({super.key});

  @override
  State<ManageRewardsPage> createState() =>
      _ManageRewardsPageState();
}

class _ManageRewardsPageState
    extends State<ManageRewardsPage> {

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final TextEditingController nameController =
      TextEditingController();

  int pointsValue = 5;
  String? editingDocId;

  /// 🔥 حفظ مكافأة
  Future<void> saveReward() async {
    if (nameController.text.isEmpty) return;

    try {
      if (editingDocId == null) {
        await _firestore
            .collection("rewards")
            .add({
          "name": nameController.text.trim(),
          "points": pointsValue,
          "createdAt":
              FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore
            .collection("rewards")
            .doc(editingDocId)
            .update({
          "name": nameController.text.trim(),
          "points": pointsValue,
        });

        editingDocId = null;
      }

      nameController.clear();
      setState(() {
        pointsValue = 5;
      });
    } catch (e) {
      print("Error: $e");
    }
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
            "إدارة المكافآت",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 25),

          /// 🟢 كارت إضافة مكافأة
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
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                const Text(
                  "اسم المكافأة",
                  style: TextStyle(
                    fontFamily: "Tajawal",
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                TextField(
                  controller: nameController,
                  style: const TextStyle(
                      fontFamily: "Tajawal"),
                  decoration: InputDecoration(
                    hintText:
                        "أدخل اسم المكافأة",
                    filled: true,
                    fillColor:
                        const Color(
                            0xFFF3F6FB),
                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                              14),
                      borderSide:
                          BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  "عدد النقاط المضافة",
                  style: TextStyle(
                    fontFamily: "Tajawal",
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets
                      .symmetric(
                          horizontal: 15,
                          vertical: 8),
                  decoration: BoxDecoration(
                    color:
                        const Color(
                            0xFFF3F6FB),
                    borderRadius:
                        BorderRadius
                            .circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment
                            .spaceBetween,
                    children: [

                      IconButton(
                        onPressed: () {
                          if (pointsValue >
                              1) {
                            setState(() {
                              pointsValue--;
                            });
                          }
                        },
                        icon:
                            const Icon(
                          Icons.remove_circle,
                          color:
                              Colors.red,
                        ),
                      ),

                      Text(
                        "$pointsValue نقطة",
                        style:
                            const TextStyle(
                          fontFamily:
                              "Tajawal",
                          fontSize: 18,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      IconButton(
                        onPressed: () {
                          setState(() {
                            pointsValue++;
                          });
                        },
                        icon:
                            const Icon(
                          Icons.add_circle,
                          color:
                              Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: saveReward,
                    icon: const Icon(
                      Icons.card_giftcard,
                      color: Colors.white,
                    ),
                    label: Text(
                      editingDocId ==
                              null
                          ? "إضافة مكافأة"
                          : "تحديث المكافأة",
                      style: const TextStyle(
                        fontFamily:
                            "Tajawal",
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Colors.white,
                      ),
                    ),
                    style:
                        ElevatedButton
                            .styleFrom(
                      backgroundColor:
                          Colors.green,
                      padding:
                          const EdgeInsets
                                  .symmetric(
                              vertical:
                                  18),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius
                                .circular(
                                    16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 35),

          const Text(
            "قائمة المكافآت",
            style: TextStyle(
              fontFamily: "Tajawal",
              fontSize: 18,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          /// 🔥 قائمة Live من Firestore
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection("rewards")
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
                      "لا يوجد مكافآت حالياً",
                      style: TextStyle(
                          fontFamily:
                              "Tajawal"),
                    ),
                  );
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
                              bottom: 18),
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
                            blurRadius: 8,
                          )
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
                                data["name"]
                                    ?? "",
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
                                "+${data["points"]} نقطة",
                                style:
                                    const TextStyle(
                                  fontFamily:
                                      "Tajawal",
                                  color:
                                      Colors.green,
                                ),
                              ),
                            ],
                          ),

                          Row(
                            children: [

                              /// ✏ تعديل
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
                                  pointsValue =
                                      data["points"];
                                  editingDocId =
                                      doc.id;
                                },
                              ),

                              /// 🗑 حذف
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
                                          "rewards")
                                      .doc(
                                          doc.id)
                                      .delete();
                                },
                              ),
                            ],
                          )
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
}
