import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_motaba/web%20dashboard/manage_rewards_page.dart';
import 'package:flutter_application_motaba/web%20dashboard/manage_students_page.dart';
import 'package:flutter_application_motaba/web%20dashboard/manage_supervisors_page.dart';
import 'package:flutter_application_motaba/web%20dashboard/manage_violations_page.dart';
import 'package:flutter_application_motaba/web%20dashboard/home.dart';
import 'package:flutter_application_motaba/web%20dashboard/sign_in_dash.dart';
import 'package:flutter_application_motaba/web%20dashboard/students_statistics_page.dart';



class DashboardLayout extends StatefulWidget {
  const DashboardLayout({super.key});

  @override
  State<DashboardLayout> createState() => _DashboardLayoutState();
}

class _DashboardLayoutState extends State<DashboardLayout> {

  int selectedIndex = 0;

  late final List<Widget> pages;

  final List<String> menuTitles = [
    "الرئيسية",
    "إضافة مخالفة",
    "إضافة مكافأة",
    "إضافة طالب",
    "إحصائيات الطلاب",
    "إضافة مشرف",
  ];

  final List<IconData> menuIcons = [
    Icons.dashboard_outlined,
    Icons.gavel_outlined,
    Icons.card_giftcard_outlined,
    Icons.person_add_alt_1_outlined,
    Icons.bar_chart_outlined,
    Icons.admin_panel_settings_outlined,
  ];

  @override
  void initState() {
    super.initState();

    pages = const [
      StudentsListPage(),
      ManageViolationsPage(),
      ManageRewardsPage(),
      ManageStudentsPage(),
      StudentsStatisticsPage(),
      ManageSupervisorsPage(),
      //AddSupervisorPage(),
    ];
  }

  @override
  Widget build(BuildContext context) {

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
body: Row(
  children: [

    /// ================= SIDEBAR (LEFT) =================
    Container(
      width: 260,
      color: Colors.white,
      child: Column(
        children: [

          /// 🔵 HEADER
          Container(
            height: 140,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF2D6CDF),
                  Color(0xFF1D4ED8),
                ],
              ),
            ),
            child: const Center(
              child: Text(
                "نظام إدارة السلوك\nالأكاديمي",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: "Tajawal",
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),

          /// 🔹 Menu Items
          Expanded(
            child: ListView.builder(
              itemCount: menuTitles.length,
              itemBuilder: (context, index) {

                final isSelected = selectedIndex == index;

                return InkWell(
                  onTap: () {
                    setState(() {
                      selectedIndex = index;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFE8F0FF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [

                        Icon(
                          menuIcons[index],
                          color: isSelected
                              ? const Color(0xFF1D4ED8)
                              : Colors.grey,
                        ),

                        const SizedBox(width: 12),

                        Text(
                          menuTitles[index],
                          style: TextStyle(
                            fontFamily: "Tajawal",
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? const Color(0xFF1D4ED8)
                                : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(),

         

          /// 🚪 Logout
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              "تسجيل خروج",
              style: TextStyle(
                fontFamily: "Tajawal",
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            onTap: () async {

  await FirebaseAuth.instance.signOut();

  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) => const DashboardSignInPage(),
    ),
    (route) => false,
  );

},

          ),

          const SizedBox(height: 15),
        ],
      ),
    ),

    /// ================= MAIN CONTENT =================
    Expanded(
      child: Column(
        children: [

          /// 🔵 Top Bar (بدون أزرار)
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                )
              ],
            ),
            alignment: Alignment.centerRight,
            child: Text(
              menuTitles[selectedIndex],
              style: const TextStyle(
                fontFamily: "Tajawal",
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          /// 🔹 Body
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: pages[selectedIndex],
            ),
          ),
        ],
      ),
    ),
  ],
),

      ),
    );
  }

 
}
