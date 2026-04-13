// ============================================================
// main_shell.dart  ✅ FIXED: Lazy loading — حل null crash + navbar فوري
// ============================================================
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/utils/app_theme.dart';
import '../calculator/calc_screen.dart';
import '../orders/client_orders_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  DateTime? _lastPressed;

  // ✅ الشاشة تُبنى فقط عند أول زيارة — تحل null crash
  final Set<int> _visited = {0};

  Widget _buildPage(int index) {
    switch (index) {
      case 0: return const HomeScreen();
      case 1: return const CalcScreen();
      case 2: return const ClientOrdersScreen();
      case 3: return const ProfileScreen();
      default: return const SizedBox.shrink();
    }
  }

  void _onTap(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _visited.add(index);
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = [
      _NavItem(icon: Icons.home_rounded,           label: l10n.home),
      _NavItem(icon: Icons.calculate_rounded,      label: l10n.calculator,  isAction: true),
      _NavItem(icon: Icons.assignment_outlined,    label: l10n.myOrders),
      _NavItem(icon: Icons.person_outline_rounded, label: l10n.profile),
    ];

    return PopScope(
      canPop: false, // نتحكم في الخروج يدوياً
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // 1. إذا لم نكن في الصفحة الرئيسية، نرجع لها أولاً
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return;
        }

        // 2. إذا كنا في الصفحة الرئيسية، نطلب التأكيد للخروج
        final now = DateTime.now();
        if (_lastPressed == null || 
            now.difference(_lastPressed!) > const Duration(seconds: 2)) {
          _lastPressed = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('اضغط مرة أخرى للخروج', style: GoogleFonts.cairo()),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        
        // الخروج الفعلي
        SystemNavigator.pop();
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: IndexedStack(
          index: _currentIndex,
          children: List.generate(4, (i) {
            if (!_visited.contains(i)) return const SizedBox.shrink();
            return _buildPage(i);
          }),
        ),
        bottomNavigationBar: _buildProfessionalNavBar(items),
      ),
    );
  }

  Widget _buildProfessionalNavBar(List<_NavItem> items) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(16),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.only(
            left: 10,
            right: 10,
            top: 10,
            bottom: 10 + MediaQuery.of(context).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: theme.cardColor.withOpacity(0.85), // خلفية زجاجية هادئة
            border: Border(
              top: BorderSide(color: theme.dividerColor, width: 1), // إطار علوي ناعم فقط
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround, // الجعل المتباعد مريحاً
            children: List.generate(items.length, (i) => _buildNavItem(i, items[i], theme)),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, _NavItem item, ThemeData theme) {
    final active = index == _currentIndex;
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.white;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onTap(index),
        borderRadius: BorderRadius.circular(16),
        splashColor: primaryColor.withOpacity(0.1),
        highlightColor: primaryColor.withOpacity(0.05),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutExpo,
          padding: EdgeInsets.symmetric(horizontal: active ? 18 : 12, vertical: 12),
          decoration: BoxDecoration(
            color: active ? primaryColor.withOpacity(0.12) : Colors.transparent, // لون تحديد مريح وهادئ
            borderRadius: BorderRadius.circular(16),
            border: active ? Border.all(color: primaryColor.withOpacity(0.1), width: 0.5) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                child: Icon(
                  item.icon,
                  key: ValueKey<bool>(active),
                  color: active ? primaryColor : primaryColor.withOpacity(0.5),
                  size: 24,
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutExpo,
                child: SizedBox(
                  width: active ? null : 0,
                  child: active
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            item.label,
                            style: GoogleFonts.cairo(
                              color: primaryColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              letterSpacing: 0.3, // تباعد مريح للعين
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final bool isAction;
  const _NavItem({required this.icon, required this.label, this.isAction = false});
}
