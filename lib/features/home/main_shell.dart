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
import '../projectes/projects_screen.dart';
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
      case 2: return const ProjectsView();
      case 3: return const ClientOrdersScreen();
      case 4: return const ProfileScreen();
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
      _NavItem(icon: Icons.folder_rounded,         label: l10n.projects),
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
              content: Text(l10n.pressBackToExit, style: GoogleFonts.cairo()),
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
          children: List.generate(5, (i) {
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
    final isDark = theme.brightness == Brightness.dark;
    final navBg = isDark ? const Color(0xFF0A0E1A) : Colors.white;
    final navBorder = isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8);

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      child: isDark 
        ? BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: _buildNavContainer(items, navBg, navBorder, isDark, theme),
          )
        : _buildNavContainer(items, navBg, navBorder, isDark, theme), // No blur in Light mode for max clarity
    );
  }

  Widget _buildNavContainer(List<_NavItem> items, Color navBg, Color navBorder, bool isDark, ThemeData theme) {
    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 12,
        bottom: 12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: navBg.withOpacity(isDark ? 0.85 : 1.0), // 100% solid in light mode
        border: Border(
          top: BorderSide(color: navBorder.withOpacity(isDark ? 0.5 : 1.0), width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D47A1).withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (i) => _buildNavItem(i, items[i], theme, isDark)),
      ),
    );
  }

  Widget _buildNavItem(int index, _NavItem item, ThemeData theme, bool isDark) {
    final active = index == _currentIndex;
    
    // Premium Blue Themes mapping
    final activeColor = isDark ? const Color(0xFF64B5F6) : const Color(0xFF0D47A1); 
    final inactiveColor = isDark ? Colors.white60 : Colors.black54;
    final highlightColor = isDark ? const Color(0xFF1565C0) : const Color(0xFF42A5F5);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onTap(index),
        borderRadius: BorderRadius.circular(16),
        splashColor: activeColor.withOpacity(0.15),
        highlightColor: activeColor.withOpacity(0.05),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          padding: EdgeInsets.symmetric(horizontal: active ? 12 : 8, vertical: 10),
          decoration: BoxDecoration(
            color: active ? activeColor.withOpacity(isDark ? 0.15 : 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: active
                ? Border.all(color: highlightColor.withOpacity(0.3), width: 1.5)
                : Border.all(color: Colors.transparent, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => RotationTransition(
                  turns: Tween(begin: 0.95, end: 1.0).animate(anim),
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: Icon(
                  item.icon,
                  key: ValueKey<bool>(active),
                  color: active ? activeColor : inactiveColor,
                  size: active ? 26 : 24,
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutBack,
                child: SizedBox(
                  width: active ? null : 0,
                  child: active
                      ? Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            item.label,
                            style: GoogleFonts.cairo(
                              color: activeColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              letterSpacing: 0.1,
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
