// ============================================================
// admin_project_detail_screen.dart
// شاشة عرض تفاصيل المشروع للأدمن — للعرض فقط
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/calculation_result.dart';
import '../../data/models/concrete_grade.dart';
import '../../data/models/reinforcement_level.dart';
import '../../data/models/structural_element.dart';
import '../../core/utils/app_theme.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../core/utils/l10n_helpers.dart';

class AdminProjectDetailScreen extends StatelessWidget {
  final CalculationResult result;
  const AdminProjectDetailScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final q = result.quantities;
    final grade = result.concreteGrade;
    final l10n = AppLocalizations.of(context)!;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: onSurface.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.arrow_forward_ios_rounded,
                          color: onSurface, size: 18),
                    ),
                  ),
                  const Spacer(),
                  Column(children: [
                    Text(l10n.projectDetails,
                        style: GoogleFonts.cairo(
                            color: onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    Text(result.referenceCode,
                        style: GoogleFonts.cairo(
                            color: onSurface.withOpacity(0.4),
                            fontSize: 10)),
                  ]),
                  const Spacer(),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 24),

              // ── Project Info ─────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      grade.color.withOpacity(0.2),
                      grade.color.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: grade.color.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: grade.color.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(grade.label,
                                style: GoogleFonts.cairo(
                                    color: grade.color,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  localizedElementLabel(
                                      l10n, result.elementType),
                                  style: GoogleFonts.cairo(
                                      color: onSurface,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                              Text(
                                '${result.reinforcementLevel.icon} '
                                '${l10n.resReinforcement(localizedReinforcementLabel(l10n, result.reinforcementLevel))} • '
                                '${grade.fck} MPa',
                                style: GoogleFonts.cairo(
                                    color: onSurface.withOpacity(0.5),
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // اسم المشروع
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: onSurface.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.folder_rounded,
                              color: AppTheme.accent, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(result.projectName,
                                style: GoogleFonts.cairo(
                                    color: onSurface,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // معرف المستخدم وتاريخ الإنشاء
                    Row(
                      children: [
                        Icon(Icons.person_outline,
                            size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${l10n.userId}: ${result.userId}',
                            style: GoogleFonts.cairo(
                                color: Colors.grey, fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.calendar_today_rounded,
                            size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          '${result.createdAt.day}/${result.createdAt.month}/${result.createdAt.year}',
                          style: GoogleFonts.cairo(
                              color: Colors.grey, fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Concrete Volume ──────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1A3A5C), const Color(0xFF0D2137)]
                        : [AppTheme.primary, AppTheme.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: AppTheme.accent.withOpacity(0.4)),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.4),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(l10n.resConcreteVolume,
                        style: GoogleFonts.cairo(
                            color: isDark
                                ? Colors.white.withOpacity(0.6)
                                : Colors.white.withOpacity(0.9),
                            fontSize: 13)),
                    const SizedBox(height: 8),
                    Text(
                      '${q.concreteWithWaste} ${l10n.resM3}',
                      style: GoogleFonts.cairo(
                        color: AppTheme.accent,
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.resNetVolume(q.concreteVolume.toString()),
                      style: GoogleFonts.cairo(
                          color: isDark
                              ? Colors.white.withOpacity(0.4)
                              : Colors.white.withOpacity(0.7),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Materials Grid ────────────────────────────────
              Text(l10n.resRequiredQuantities,
                  style: GoogleFonts.cairo(
                      color: onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),

              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  _MaterialCard(
                    icon: '🏭',
                    label: l10n.resCement,
                    value: '${q.cementKg} ${l10n.resKg}',
                    sub: '${q.cementBags.ceil()} ${l10n.resBag}',
                    color: Colors.grey.shade400,
                  ),
                  _MaterialCard(
                    icon: '🏖️',
                    label: l10n.resSand,
                    value: '${q.sandM3} ${l10n.resM3}',
                    sub: '${q.sandKg} ${l10n.resKg}',
                    color: Colors.amber.shade300,
                  ),
                  _MaterialCard(
                    icon: '🪨',
                    label: l10n.resGravel,
                    value: '${q.gravelM3} ${l10n.resM3}',
                    sub: '${q.gravelKg} ${l10n.resKg}',
                    color: Colors.brown.shade300,
                  ),
                  _MaterialCard(
                    icon: '💧',
                    label: l10n.resWater,
                    value: '${q.waterLitres} ${l10n.resLiter}',
                    sub: l10n.resWcRatio(
                        result.concreteGrade.wcRatio.toString()),
                    color: Colors.blue.shade300,
                  ),
                  _MaterialCard(
                    icon: '🔩',
                    label: l10n.resSteel,
                    value: '${q.steelTons} ${l10n.resTon}',
                    sub: '${q.steelKg} ${l10n.resKg}',
                    color: Colors.red.shade300,
                  ),
                  _MaterialCard(
                    icon: '📊',
                    label: l10n.resMixRatio,
                    value: l10n.resWcRatio(
                        result.concreteGrade.wcRatio.toString()),
                    sub: 'ACI 211.1',
                    color: AppTheme.accent,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Dimensions Summary ────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: onSurface.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: onSurface.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.resInputDimensions,
                        style: GoogleFonts.cairo(
                            color: onSurface.withOpacity(0.6),
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: result.dimensions.entries
                          .map((e) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: onSurface.withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${e.key}: ${e.value}${e.key == 'count' ? '' : l10n.dimUnitMeter}',
                                  style: GoogleFonts.cairo(
                                      color: onSurface, fontSize: 12),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Back button ────────────────────────────────
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: onSurface.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: onSurface.withOpacity(0.1)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.arrow_back_rounded,
                          color: onSurface.withOpacity(0.6), size: 18),
                      const SizedBox(width: 8),
                      Text(l10n.backToProjects,
                          style: GoogleFonts.cairo(
                            color: onSurface.withOpacity(0.7),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Material Card Widget ──────────────────────────────────────
class _MaterialCard extends StatelessWidget {
  final String icon, label, value, sub;
  final Color color;

  const _MaterialCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(label,
                style: GoogleFonts.cairo(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6),
                    fontSize: 12)),
          ]),
          const Spacer(),
          Text(value,
              style: GoogleFonts.cairo(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              )),
          Text(sub,
              style: GoogleFonts.cairo(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.4),
                  fontSize: 11)),
        ],
      ),
    );
  }
}
