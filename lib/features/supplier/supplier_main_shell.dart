// ============================================================
// supplier_main_shell.dart
// الهيكل الرئيسي لواجهة المورد مع شريط التنقل السفلي
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'supplier_dashboard_screen.dart';
import '../orders/supplier_requests_screen.dart';
import 'supplier_settings_screen.dart';

class SupplierMainShell extends StatefulWidget {
  const SupplierMainShell({super.key});

  @override
  State<SupplierMainShell> createState() => _SupplierMainShellState();
}

class _SupplierMainShellState extends State<SupplierMainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const SupplierDashboardScreen(), // 0: قائمة الأسعار
    const SupplierRequestsScreen(),  // 1: الطلبات الواردة
    const SupplierSettingsScreen(),  // 2: الإعدادات والملف الشخصي
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2_rounded),
              label: 'قائمة الأسعار',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inbox_outlined),
              activeIcon: Icon(Icons.inbox_rounded),
              label: 'الطلبات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings_rounded),
              label: 'الإعدادات',
            ),
          ],
        ),
      ),
    );
  }
}
