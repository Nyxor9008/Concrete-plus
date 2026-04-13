import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';
import '../../providers/theme_provider.dart';

// ============================================================
// 🎨 Calm Admin Dashboard Theme Helpers
// ============================================================
class _AdminColors {
  static Color background(BuildContext context) => Theme.of(context).scaffoldBackgroundColor;
  static Color surface(BuildContext context) => Theme.of(context).cardColor;
  static Color text(BuildContext context) => Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
  static Color textMuted(BuildContext context) => (Theme.of(context).textTheme.bodyMedium?.color ?? Colors.grey).withOpacity(0.7);
  static Color primary(BuildContext context) => Theme.of(context).primaryColor;
  static Color accent(BuildContext context) => AppTheme.accent;
  static Color error(BuildContext context) => AppTheme.error;
  static Color success(BuildContext context) => AppTheme.success;
  static Color warning(BuildContext context) => AppTheme.accent; // fallback
}

// ============================================================
// 🎨 Calm Dark Admin Dashboard Colors
// ============================================================
class _ThemeTile extends StatelessWidget {
  const _ThemeTile();

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDark;
    final l10n = AppLocalizations.of(context)!;

    return InkWell(
      onTap: () => themeProvider.toggle(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, shape: BoxShape.circle),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: Theme.of(context).primaryColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                isDark ? l10n.lightMode : l10n.darkMode,
                style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700, color: (Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white)),
              ),
            ),
            Switch(
              value: isDark,
              onChanged: (_) => themeProvider.toggle(),
              activeColor: Theme.of(context).primaryColor,
            ),
          ],
        ),
      ),
    );
  }
}

// Colors are now retrieved dynamically from Theme.of(context)
// or AppTheme to ensure consistency.

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  int _selectedIndex = 0; // Default to Dashboard
  DateTime? _lastPressed;

  void _onItemTapped(int index) {
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: false, // تحكم يدوي بالخروج
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // 1. الرجوع للوحة التحكم إذا كنا في صفحة فرعية داخلية
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
          return;
        }

        // 2. التحقق من الضغط المزدوج للخروج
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

        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: _AdminColors.background(context),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: child,
          ),
          child: _buildBody(context, l10n),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n) {
    switch (_selectedIndex) {
      case 0:
        return _AdminDashboardView(
          onNavigate: (index) {
            if (index == 0) return; // Already on dashboard
            _onItemTapped(index);
          },
          key: const ValueKey(0),
        );
      case 1:
        return _UsersManagementView(
          onBack: () => _onItemTapped(0),
          key: const ValueKey(1)
        );
      case 2:
        return _SettingsView(
          onBack: () => _onItemTapped(0),
          key: const ValueKey(2)
        );
      case 3:
      default:
        return _buildComingView(context, l10n.reports, Icons.insert_chart_rounded, l10n);
    }
  }

  Widget _buildComingView(BuildContext context, String title, IconData icon, AppLocalizations l10n) {
    return Scaffold(
      backgroundColor: _AdminColors.background(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: _AdminColors.text(context)),
          onPressed: () => _onItemTapped(0),
        ),
        title: Text(title, style: GoogleFonts.cairo(color: _AdminColors.text(context), fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: _buildComingSoon(context, title, icon, l10n),
    );
  }

  Widget _buildComingSoon(BuildContext context, String title, IconData icon, AppLocalizations l10n, {Key? key}) {
    return Container(
      key: key,
      width: double.infinity,
      color: _AdminColors.background(context),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: _AdminColors.warning(context).withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, size: 64, color: _AdminColors.warning(context)),
          ),
          const SizedBox(height: 24),
          Text(title, style: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.w800, color: _AdminColors.text(context)), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(l10n.comingSoon, style: GoogleFonts.cairo(fontSize: 14, color: _AdminColors.textMuted(context)), textAlign: TextAlign.center),
        ],
      ),
    );
  }

}

// ============================================================
// 1️⃣ Users Management Screen (Tabs: Pending, Accepted, Rejected, All)
// ============================================================
// 1️⃣ Modern Unified Users Management
// ============================================================
enum _UserFilter { all, pending, active, rejected }

class _UsersManagementView extends StatefulWidget {
  final VoidCallback onBack;
  const _UsersManagementView({required this.onBack, Key? key}) : super(key: key);

  @override
  State<_UsersManagementView> createState() => _UsersManagementViewState();
}

class _UsersManagementViewState extends State<_UsersManagementView> {
  _UserFilter _currentFilter = _UserFilter.all;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: _AdminColors.background(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: _AdminColors.text(context)),
          onPressed: widget.onBack,
        ),
        title: Text(l10n.members, style: GoogleFonts.cairo(color: _AdminColors.text(context), fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: Column(
        children: [
          _buildHeader(l10n),
          _buildFilterBar(l10n),
          _buildSearchBar(l10n),
          const SizedBox(height: 12),
          Expanded(
            child: _buildUnifiedUserList(l10n),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.manageUsers, style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.w800, color: _AdminColors.text(context), letterSpacing: -0.5)),
                Text(l10n.adminControlDesc, style: GoogleFonts.cairo(fontSize: 13, color: _AdminColors.textMuted(context))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(AppLocalizations l10n) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _filterChip(_UserFilter.all, l10n.all),
          _filterChipWithStream(_UserFilter.pending, l10n.pendingRequests, AuthService().pendingSuppliersStream()),
          _filterChip(_UserFilter.active, l10n.acceptedRequests),
          _filterChip(_UserFilter.rejected, l10n.rejectedRequests),
        ],
      ),
    );
  }

  Widget _filterChip(_UserFilter filter, String label) {
    final isSelected = _currentFilter == filter;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label, style: GoogleFonts.cairo(fontSize: 12, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600)),
        selected: isSelected,
        onSelected: (v) => setState(() => _currentFilter = filter),
        backgroundColor: _AdminColors.surface(context),
        selectedColor: _AdminColors.primary(context),
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(color: isSelected ? Colors.white : _AdminColors.textMuted(context)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100), side: BorderSide(color: isSelected ? Colors.transparent : _AdminColors.textMuted(context).withOpacity(0.1))),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  Widget _filterChipWithStream(_UserFilter filter, String label, Stream<List<AppUser>> stream) {
    return StreamBuilder<List<AppUser>>(
      stream: stream,
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        final finalLabel = count > 0 ? '$label ($count)' : label;
        return _filterChip(filter, finalLabel);
      },
    );
  }

  Widget _buildSearchBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v),
        style: GoogleFonts.cairo(color: _AdminColors.text(context), fontSize: 14),
        decoration: InputDecoration(
          hintText: l10n.search,
          hintStyle: GoogleFonts.cairo(color: _AdminColors.textMuted(context)),
          prefixIcon: Icon(Icons.search_rounded, color: _AdminColors.primary(context)),
          filled: true,
          fillColor: _AdminColors.surface(context),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _AdminColors.text(context).withValues(alpha: 0.05))),
        ),
      ),
    );
  }

  Widget _buildUnifiedUserList(AppLocalizations l10n) {
    return StreamBuilder<List<AppUser>>(
      stream: AuthService().allUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: _AdminColors.primary(context)));
        }
        var users = snapshot.data ?? [];

        // 1. Backend/Status Filter
        if (_currentFilter == _UserFilter.pending) {
          users = users.where((u) => u.isPendingSupplier).toList();
        } else if (_currentFilter == _UserFilter.active) {
          users = users.where((u) => u.isSupplierActive || (u.isClient && u.isActive)).toList();
        } else if (_currentFilter == _UserFilter.rejected) {
          users = users.where((u) => u.isSupplier && u.supplierStatus == SupplierStatus.rejected).toList();
        }

        // 2. Search Query Filter
        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.toLowerCase();
          users = users.where((u) =>
              u.fullName.toLowerCase().contains(query) ||
              u.email.toLowerCase().contains(query) ||
              (u.phoneNumber?.contains(query) ?? false)).toList();
        }

        if (users.isEmpty) {
          return _buildEmptyState(
            context,
            icon: Icons.people_outline_rounded,
            iconColor: _AdminColors.textMuted(context),
            title: l10n.noResults,
            subtitle: l10n.searchHint,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
          physics: const BouncingScrollPhysics(),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final user = users[i];
            if (user.isPendingSupplier) {
              return _PendingSupplierCard(user: user);
            }
            return _UserCard(user: user);
          },
        );
      },
    );
  }
}


// ── Shared empty state helper ──────────────────────────────
Widget _buildEmptyState(
  BuildContext context, {
  required IconData icon,
  required Color iconColor,
  required String title,
  required String subtitle,
}) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, size: 64, color: iconColor),
        ),
        const SizedBox(height: 24),
        Builder(
          builder: (context) {
            return Column(
              children: [
                Text(title, style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w800, color: _AdminColors.text(context)), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(subtitle, style: GoogleFonts.cairo(fontSize: 14, color: _AdminColors.textMuted(context)), textAlign: TextAlign.center),
              ],
            );
          }
        ),
      ],
    ),
  );
}

class _PendingSupplierCard extends StatelessWidget {
  final AppUser user;
  const _PendingSupplierCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _AdminColors.surface(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _AdminColors.text(context).withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_AdminColors.warning(context), const Color(0xFFFCD34D)]),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [BoxShadow(color: _AdminColors.warning(context).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
                ),
                child: Center(
                  child: Text(
                    user.fullName.isNotEmpty ? user.fullName[0] : '?',
                    style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800, color: _AdminColors.text(context))),
                    Text(user.email, style: GoogleFonts.cairo(fontSize: 13, color: _AdminColors.textMuted(context))),
                    if (user.phoneNumber != null)
                      Text(user.phoneNumber!, style: GoogleFonts.cairo(fontSize: 13, color: _AdminColors.textMuted(context))),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer_rounded, size: 14, color: AppTheme.accent),
                    const SizedBox(width: 4),
                    Text(l10n.pending, style: GoogleFonts.cairo(fontSize: 13, color: AppTheme.accent, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _updateStatus(context, user.uid, SupplierStatus.active),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(l10n.approve, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 14)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _confirmReject(context, user),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(l10n.reject, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 14)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.error.withOpacity(0.1),
                    foregroundColor: AppTheme.error,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _updateStatus(BuildContext context, String uid, SupplierStatus status) async {
    await AuthService().updateSupplierStatus(uid, status);
    HapticFeedback.lightImpact();
  }

  void _confirmReject(BuildContext context, AppUser user) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: _AdminColors.surface(context),
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 50, height: 6, decoration: BoxDecoration(color: _AdminColors.textMuted(context).withOpacity(0.2), borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: _AdminColors.error(context).withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(Icons.warning_amber_rounded, size: 48, color: _AdminColors.error(context)),
            ),
            const SizedBox(height: 24),
            Text(l10n.confirmReject, style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.w800, color: _AdminColors.text(context))),
            const SizedBox(height: 8),
            Text(l10n.rejectConfirmText(user.fullName), 
                textAlign: TextAlign.center, style: GoogleFonts.cairo(fontSize: 15, color: _AdminColors.textMuted(context))),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _updateStatus(context, user.uid, SupplierStatus.rejected);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _AdminColors.error(context), foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    child: Text(l10n.yesReject, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _AdminColors.text(context),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: _AdminColors.textMuted(context).withOpacity(0.2), width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    child: Text(l10n.cancel, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}


class _UserCard extends StatelessWidget {
  final AppUser user;
  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final roleColor = AppTheme.roleColor(user.role.name);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AdminColors.surface(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _AdminColors.text(context).withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(
                user.fullName.isNotEmpty ? user.fullName[0] : '?',
                style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.w800, color: roleColor),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(user.fullName, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 16, color: _AdminColors.text(context)), overflow: TextOverflow.ellipsis),
                    ),
                    _StatusBadge(user: user),
                  ],
                ),
                const SizedBox(height: 2),
                Text(user.email, style: GoogleFonts.cairo(fontSize: 13, color: Theme.of(context).textTheme.bodyMedium?.color)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.account_circle_rounded, size: 14, color: roleColor),
                    const SizedBox(width: 4),
                    Text(user.role.label, style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: roleColor)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: _AdminColors.textMuted(context)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            color: _AdminColors.surface(context),
            itemBuilder: (_) => [
              if (user.isSupplier) ...[
                if (user.supplierStatus != SupplierStatus.active)
                  _buildMenuItem(context, 'approve', l10n.activateAccount, Icons.check_circle_rounded, _AdminColors.success(context)),
                if (user.supplierStatus != SupplierStatus.suspended)
                  _buildMenuItem(context, 'suspend', l10n.suspend, Icons.pause_circle_rounded, _AdminColors.warning(context)),
                if (user.supplierStatus != SupplierStatus.rejected)
                  _buildMenuItem(context, 'reject', l10n.finalRejection, Icons.cancel_rounded, _AdminColors.error(context)),
              ],
            ],
            onSelected: (action) async {
              final service = AuthService();
              if (action == 'approve') await service.updateSupplierStatus(user.uid, SupplierStatus.active);
              if (action == 'suspend') await service.updateSupplierStatus(user.uid, SupplierStatus.suspended);
              if (action == 'reject') await service.updateSupplierStatus(user.uid, SupplierStatus.rejected);
            },
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildMenuItem(BuildContext context, String value, String text, IconData icon, Color color) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Text(text, style: GoogleFonts.cairo(color: _AdminColors.text(context), fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ============================================================
// ─ Status Badge Helper
// ============================================================
class _StatusBadge extends StatelessWidget {
  final AppUser user;
  const _StatusBadge({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    Color color;
    String label;
    if (user.isSupplier && user.supplierStatus != null) {
      switch (user.supplierStatus!) {
        case SupplierStatus.pending: color = _AdminColors.accent(context); label = l10n.pending; break;
        case SupplierStatus.active: color = _AdminColors.success(context); label = l10n.active; break;
        case SupplierStatus.rejected: color = _AdminColors.error(context); label = l10n.rejected; break;
        case SupplierStatus.suspended: color = _AdminColors.textMuted(context); label = l10n.suspended; break;
      }
    } else {
      color = user.isActive ? _AdminColors.success(context) : _AdminColors.error(context);
      label = user.isActive ? l10n.enabled : l10n.suspended;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
      child: Text(label, style: GoogleFonts.cairo(fontSize: 11, color: color, fontWeight: FontWeight.w800)),
    );
  }
}
class _SettingsView extends StatelessWidget {
  final VoidCallback onBack;
  const _SettingsView({required this.onBack, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: _AdminColors.background(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: _AdminColors.text(context)),
          onPressed: onBack,
        ),
        title: Text(l10n.settings, style: GoogleFonts.cairo(color: _AdminColors.text(context), fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            decoration: BoxDecoration(
              color: _AdminColors.surface(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _AdminColors.text(context).withOpacity(0.05)),
            ),
            child: Column(
              children: [
                const _LanguageTile(isTop: true),
                Divider(color: _AdminColors.text(context).withOpacity(0.05), height: 1, thickness: 1, indent: 20, endIndent: 20),
                const _ThemeTile(),
                Divider(color: _AdminColors.text(context).withOpacity(0.05), height: 1, thickness: 1, indent: 20, endIndent: 20),
                _SettingsTile(icon: Icons.notifications_active_rounded, title: l10n.notifications, value: l10n.enabled),
                Divider(color: _AdminColors.text(context).withOpacity(0.05), height: 1, thickness: 1, indent: 20, endIndent: 20),
                _SettingsTile(icon: Icons.security_rounded, title: l10n.security, value: l10n.update, isBottom: true),
              ],
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () async {
              HapticFeedback.heavyImpact();
              await AuthService().signOut();
              if (context.mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
            },
            icon: const Icon(Icons.logout_rounded, size: 22),
            label: Text(l10n.logout, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _AdminColors.surface(context), foregroundColor: _AdminColors.error(context), elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: _AdminColors.error(context).withOpacity(0.3), width: 1.5)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final bool isTop, isBottom;
  const _SettingsTile({required this.icon, required this.title, required this.value, this.isTop = false, this.isBottom = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.only(topLeft: Radius.circular(isTop ? 8 : 0), topRight: Radius.circular(isTop ? 8 : 0), bottomLeft: Radius.circular(isBottom ? 8 : 0), bottomRight: Radius.circular(isBottom ? 8 : 0)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10), 
              decoration: BoxDecoration(color: _AdminColors.primary(context).withOpacity(0.08), shape: BoxShape.circle), 
              child: Icon(icon, color: _AdminColors.primary(context), size: 20)
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(title, style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700, color: _AdminColors.text(context)))),
            Text(value, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w600, color: _AdminColors.textMuted(context))),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _AdminColors.textMuted(context).withOpacity(0.3)),
          ],
        ),
      ),
    );
  }
}
// ── Language Tile ─────────────────────────────────────────────────────────
class _LanguageTile extends StatelessWidget {
  final bool isTop;
  const _LanguageTile({this.isTop = false});

  static const _languages = [
    {'flag': '🇸🇦', 'name': 'العربية', 'code': 'ar'},
    {'flag': '🇬🇧', 'name': 'English', 'code': 'en'},
    {'flag': '🇨🇳', 'name': '中文', 'code': 'zh'},
    {'flag': '🇫🇷', 'name': 'Français', 'code': 'fr'},
  ];

  String _currentLangName(BuildContext context) {
    final code = Provider.of<LocaleProvider>(context).locale.languageCode;
    return _languages.firstWhere((l) => l['code'] == code,
        orElse: () => _languages[0])['name']!;
  }

  void _showPicker(BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: (Theme.of(context).textTheme.bodyMedium?.color ?? Colors.grey).withOpacity(0.3), borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              Text(AppLocalizations.of(context)!.language, style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w800, color: (Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white))),
              const SizedBox(height: 20),
              ..._languages.map((lang) {
                final isSelected = provider.locale.languageCode == lang['code'];
                return GestureDetector(
                  onTap: () {
                    provider.setLocale(Locale(lang['code']!));
                    Navigator.pop(context);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? Theme.of(context).primaryColor.withOpacity(0.12) : Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? Theme.of(context).primaryColor : (Theme.of(context).textTheme.bodyMedium?.color ?? Colors.grey).withOpacity(0.2),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(lang['flag']!, style: const TextStyle(fontSize: 26)),
                        const SizedBox(width: 16),
                        Text(lang['name']!, style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700, color: (Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white))),
                        const Spacer(),
                        if (isSelected) Icon(Icons.check_circle_rounded, color: Theme.of(context).primaryColor, size: 22),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showPicker(context),
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(isTop ? 8 : 0),
        topRight: Radius.circular(isTop ? 8 : 0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10), 
              decoration: BoxDecoration(color: _AdminColors.primary(context).withOpacity(0.08), shape: BoxShape.circle), 
              child: Icon(Icons.language_rounded, color: _AdminColors.primary(context), size: 20)
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(AppLocalizations.of(context)!.language, style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700, color: _AdminColors.text(context)))),
            Text(_currentLangName(context), style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w600, color: _AdminColors.textMuted(context))),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _AdminColors.textMuted(context).withOpacity(0.3)),
          ],
        ),
      ),
    );
  }
}









// ============================================================
// 📊 New Grid Dashboard View
// ============================================================
class _AdminDashboardView extends StatelessWidget {
  final Function(int) onNavigate;
  const _AdminDashboardView({required this.onNavigate, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Container(
      color: _AdminColors.background(context),
      child: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────────────
          SliverAppBar(
            backgroundColor: _AdminColors.background(context),
            floating: true,
            centerTitle: true,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.logout_rounded, color: _AdminColors.text(context)),
              onPressed: () => _confirmLogout(context),
            ),
            title: Text(l10n.dashboard, style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w800, color: _AdminColors.text(context))),
            actions: [
               const _ThemeToggleSmall(),
               IconButton(
                 icon: Icon(Icons.notifications_none_rounded, color: _AdminColors.text(context)),
                 onPressed: () {},
               ),
               const SizedBox(width: 8),
            ],
          ),

          // ── Stats Summary (Optional/Modern) ─────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Text(
                l10n.welcome,
                style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.w800, color: _AdminColors.text(context)),
              ),
            ),
          ),

          // ── Grid Cards ──────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.95,
              ),
              delegate: SliverChildListDelegate([
                _DashboardCard(
                  title: l10n.manageUsers,
                  icon: Icons.people_alt_rounded,
                  onTap: () => onNavigate(1),
                ),
                _DashboardCard(
                  title: l10n.reports,
                  icon: Icons.analytics_rounded,
                  onTap: () => onNavigate(3),
                ),
                _DashboardCard(
                  title: l10n.incomingRequests,
                  icon: Icons.receipt_long_rounded,
                  onTap: () => _showComingSoon(context, l10n.incomingRequests),
                ),
                _DashboardCard(
                  title: l10n.engineeringStandards,
                  icon: Icons.architecture_rounded,
                  onTap: () => _showComingSoon(context, l10n.engineeringStandards),
                ),
                _DashboardCard(
                  title: l10n.notifications,
                  icon: Icons.notifications_active_rounded,
                  onTap: () {},
                ),
                _DashboardCard(
                  title: l10n.generalSettings,
                  icon: Icons.settings_suggest_rounded,
                  onTap: () => onNavigate(2),
                ),
                _DashboardCard(
                  title: l10n.profile,
                  icon: Icons.person_pin_rounded,
                  onTap: () {},
                ),
                _DashboardCard(
                  title: l10n.logout,
                  icon: Icons.power_settings_new_rounded,
                  onTap: () => _confirmLogout(context),
                  isDestructive: true,
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature 🚧 قريباً', style: GoogleFonts.cairo(color: _AdminColors.text(context))),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _AdminColors.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _AdminColors.surface(context),
        title: Text(l10n.logout, style: GoogleFonts.cairo(color: _AdminColors.text(context))),
        content: Text(l10n.logoutConfirm, style: GoogleFonts.cairo(color: _AdminColors.textMuted(context))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel, style: GoogleFonts.cairo(color: _AdminColors.textMuted(context)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.logout, style: GoogleFonts.cairo(color: _AdminColors.error(context)))),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await AuthService().signOut();
      if (context.mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;

  const _DashboardCard({
    required this.title,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(28),
        child: Container(
          decoration: BoxDecoration(
            color: _AdminColors.surface(context),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withOpacity(0.03)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (isDestructive ? _AdminColors.error(context) : _AdminColors.warning(context)).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: isDestructive ? _AdminColors.error(context) : _AdminColors.warning(context),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _AdminColors.text(context).withOpacity(0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeToggleSmall extends StatelessWidget {
  const _ThemeToggleSmall();
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return IconButton(
      icon: Icon(
        themeProvider.isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
        color: _AdminColors.text(context),
        size: 20,
      ),
      onPressed: () => themeProvider.toggle(),
    );
  }
}
