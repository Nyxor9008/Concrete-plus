//شاشة عرض النتائج و التكلفة

// ============================================================
// result_screen.dart
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tiez/data/models/concrete_grade.dart';
import 'package:tiez/data/models/reinforcement_level.dart';
import 'package:tiez/data/models/structural_element.dart';
import 'package:tiez/features/marketplace/marketplace_screen.dart';
import '../../data/models/calculation_result.dart';
import '../../core/utils/app_theme.dart';
import '../../data/services/pdf_service.dart';
import '../home/home_screen.dart';
import '../orders/send_request_screen.dart';

class ResultScreen extends StatefulWidget {
  final CalculationResult result;
  const ResultScreen({super.key, required this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _scaleAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.elasticOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.result.quantities;
    final grade = widget.result.concreteGrade;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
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
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.arrow_forward_ios_rounded,
                            color: Theme.of(context).colorScheme.onSurface, size: 18),
                      ),
                    ),
                    const Spacer(),
                    Column(children: [
                      Text('نتائج الحساب',
                          style: GoogleFonts.cairo(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      Text(widget.result.referenceCode,
                          style: GoogleFonts.cairo(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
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
                  child: Row(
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
                            Text(widget.result.elementType.label,
                                style: GoogleFonts.cairo(
                                    color: Theme.of(context).colorScheme.onSurface,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                            Text(
                              '${widget.result.reinforcementLevel.icon} '
                              'تسليح ${widget.result.reinforcementLevel.label} • '
                              '${grade.fck} MPa',
                              style: GoogleFonts.cairo(
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Concrete Volume ──────────────────────────────
                ScaleTransition(
                  scale: _scaleAnim,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: Theme.of(context).brightness == Brightness.dark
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
                        Text('حجم الخرسانة',
                            style: GoogleFonts.cairo(
                                color: Theme.of(context).brightness == Brightness.dark 
                                    ? Colors.white.withOpacity(0.6)
                                    : Colors.white.withOpacity(0.9),
                                fontSize: 13)),
                        const SizedBox(height: 8),
                        Text(
                          '${q.concreteWithWaste} م³',
                          style: GoogleFonts.cairo(
                            color: AppTheme.accent,
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'صافي: ${q.concreteVolume} م³ + هدر 5%',
                          style: GoogleFonts.cairo(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withOpacity(0.4)
                                  : Colors.white.withOpacity(0.7),
                              fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Materials Grid ────────────────────────────────
                Text('الكميات المطلوبة',
                    style: GoogleFonts.cairo(
                        color: Theme.of(context).colorScheme.onSurface,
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
                      label: 'أسمنت',
                      value: '${q.cementKg} كجم',
                      sub: '${q.cementBags.ceil()} كيس (50 كجم)',
                      color: Colors.grey.shade400,
                    ),
                    _MaterialCard(
                      icon: '🏖️',
                      label: 'رمل',
                      value: '${q.sandM3} م³',
                      sub: '${q.sandKg} كجم',
                      color: Colors.amber.shade300,
                    ),
                    _MaterialCard(
                      icon: '🪨',
                      label: 'حصى',
                      value: '${q.gravelM3} م³',
                      sub: '${q.gravelKg} كجم',
                      color: Colors.brown.shade300,
                    ),
                    _MaterialCard(
                      icon: '💧',
                      label: 'ماء',
                      value: '${q.waterLitres} لتر',
                      sub: 'نسبة م/أ: ${widget.result.concreteGrade.wcRatio}',
                      color: Colors.blue.shade300,
                    ),
                    _MaterialCard(
                      icon: '🔩',
                      label: 'حديد تسليح',
                      value: '${q.steelTons} طن',
                      sub: '${q.steelKg} كجم',
                      color: Colors.red.shade300,
                    ),
                    _MaterialCard(
                      icon: '📊',
                      label: 'نسبة الخلط',
                      value: 'W/C = ${widget.result.concreteGrade.wcRatio}',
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
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الأبعاد المُدخلة',
                          style: GoogleFonts.cairo(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.result.dimensions.entries
                            .map((e) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    // '${e.key}: ${e.value} م',
                                    '${e.key}: ${e.value}${e.key=='count'?'':'م'}',

                                    style: GoogleFonts.cairo(
                                        color: Theme.of(context).colorScheme.onSurface, fontSize: 12),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── Action Buttons ────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.picture_as_pdf_rounded,
                        label: 'تصدير PDF',
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withOpacity(0.15)
                            : Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                        textColor: Theme.of(context).colorScheme.onSurface,
                        onTap: () async {
                          try {
                            await PdfService.shareReport(widget.result);
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('فشل تصدير التقرير: $e',
                                  style: GoogleFonts.cairo()),
                              backgroundColor: AppTheme.error,
                            ));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.home_rounded,
                        label: 'الرئيسية',
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withOpacity(0.15)
                            : Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                        textColor: Theme.of(context).colorScheme.onSurface,
                        onTap: () => Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const HomeScreen()),
                          (_) => false,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ActionButton(
                  icon: Icons.compare_arrows_rounded,
                  label: 'مقارنة الموردين (أسعار المواد)',
                  color: AppTheme.accent,
                  textColor: Colors.white,
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => MarketplaceScreen(
                                  quantities: widget.result.quantities,
                                )));
                  },
                ),
                const SizedBox(height: 12),

                // ── زر إرسال طلب (جديد) ─────────────────────────
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SendRequestScreen(
                          quantities: widget.result.quantities),
                    ),
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7D32).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFF2E7D32).withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.send_rounded,
                            color: Color(0xFF2E7D32), size: 18),
                        const SizedBox(width: 8),
                        Text('إرسال طلب للمورد',
                            style: GoogleFonts.cairo(
                              color: const Color(0xFF2E7D32),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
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
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 12)),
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
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11)),
        ],
      ),
    );
  }
}

// ── Action Button ─────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: textColor, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  )),
            ),
          ],
        ),
      ),
    );
  }
}

