// ============================================================
// comparison_screen.dart
// شاشة مقارنة الموردين — جدول احترافي يعرض أسعار المواد لكل مورد
// يُلوّن السعر الأقل بالأخضر تلقائياً
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/currency.dart';
import '../../data/models/price_quote.dart';
import '../../data/models/supplier_product.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class ComparisonScreen extends StatelessWidget {
  // قائمة الموردين المختارين للمقارنة (2-3 موردين)
  final List<PriceQuote> quotes;
  // العملة المختارة للعرض
  final AppCurrency currency;

  const ComparisonScreen({
    super.key,
    required this.quotes,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // ── بطاقة ملخص الفائز ──────────────
                      _buildWinnerCard(context),
                      const SizedBox(height: 24),

                      // ── جدول المقارنة ───────────────────
                      _buildSectionTitle(AppLocalizations.of(context)!.cmpDetailedComparison, context),
                      const SizedBox(height: 12),
                      _buildComparisonTable(context),
                      const SizedBox(height: 24),

                      // ── مقارنة التقييمات ─────────────────
                      _buildSectionTitle(AppLocalizations.of(context)!.cmpRatingComparison, context),
                      const SizedBox(height: 12),
                      _buildRatingComparison(context),
                      const SizedBox(height: 24),

                      // ── مقارنة شروط التوصيل ──────────────
                      _buildSectionTitle(AppLocalizations.of(context)!.cmpDeliveryTerms, context),
                      const SizedBox(height: 12),
                      _buildDeliveryComparison(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }

  // ── الترويسة ─────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.arrow_forward_ios_rounded,
                  color: Theme.of(context).colorScheme.onSurface, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppLocalizations.of(context)!.cmpTitle,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
              Text(AppLocalizations.of(context)!.cmpSuppliersSelected(quotes.length.toString()),
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  // ── بطاقة الفائز (أرخص إجمالاً) ─────────────────────────
  Widget _buildWinnerCard(BuildContext context) {
    // نجد المورد الأرخص إجمالاً
    final winner =
        quotes.reduce((a, b) => a.total < b.total ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: Theme.of(context).brightness == Brightness.dark
              ? [const Color(0xFF1B4332), const Color(0xFF2D6A4F)]
              : [const Color(0xFFE8F5E9), const Color(0xFFC8E6C9)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.success.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          // أيقونة الكأس
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('🏆', style: TextStyle(fontSize: 28)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context)!.cmpBestPrice,
                    style: GoogleFonts.cairo(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.green.shade300
                            : Colors.green.shade700,
                        fontSize: 12)),
                Text(winner.supplierName,
                    style: GoogleFonts.cairo(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.green.shade900,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                Text(
                  CurrencyConverter.format(
                      amount: winner.total, currency: currency),
                  style: GoogleFonts.cairo(
                      color: AppTheme.success,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── عنوان قسم ────────────────────────────────────────────
  Widget _buildSectionTitle(String title, BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(title,
          style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700)),
    );
  }

  // ── جدول المقارنة التفصيلية ──────────────────────────────
  Widget _buildComparisonTable(BuildContext context) {
    // جمع جميع أنواع المواد الموجودة عبر جميع الموردين
    final allTypes = <SupplierMaterialType>{};
    for (final q in quotes) {
      for (final item in q.items) {
        allTypes.add(item.materialType);
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          // ── رأس الجدول (أسماء الموردين) ─────────────────
          _buildTableHeader(context),
          // ── صف لكل نوع مادة ─────────────────────────────
          ...allTypes.map((type) => _buildMaterialRow(type, context)),
          // ── فاصل ────────────────────────────────────────
          Divider(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1), height: 1),
          // ── صف الإجمالي ──────────────────────────────────
          _buildTotalRow(context),
        ],
      ),
    );
  }

  // ── رأس جدول المقارنة ────────────────────────────────────
  Widget _buildTableHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          // عمود نوع المادة
          const Expanded(flex: 2, child: SizedBox()),
          // عمود لكل مورد
          ...quotes.map((q) => Expanded(
                flex: 2,
                child: Center(
                  child: Text(
                    q.supplierName,
                    style: GoogleFonts.cairo(
                        color: AppTheme.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  // ── صف مادة واحدة في الجدول ──────────────────────────────
  Widget _buildMaterialRow(SupplierMaterialType type, BuildContext context) {
    // نجد الأسعار الكلية لهذه المادة من كل مورد
    final costs = quotes
        .map((q) => q.itemFor(type)?.totalCost)
        .toList();

    // نجد أقل سعر لتلوينه بالأخضر
    final validCosts = costs.whereType<double>().toList();
    final minCost =
        validCosts.isNotEmpty ? validCosts.reduce((a, b) => a < b ? a : b) : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
            bottom: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.06))),
      ),
      child: Row(
        children: [
          // اسم المادة مع أيقونتها
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Icon(type.icon, color: type.color, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(type.label,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          fontSize: 11),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          // السعر من كل مورد
          ...List.generate(quotes.length, (i) {
            final cost = costs[i];
            final isMin = cost != null && cost == minCost;
            return Expanded(
              flex: 2,
              child: Center(
                child: cost != null
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: isMin
                            ? BoxDecoration(
                                color: AppTheme.success.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color:
                                        AppTheme.success.withOpacity(0.4)),
                              )
                            : null,
                        child: Text(
                          CurrencyConverter.format(
                              amount: cost,
                              currency: currency,
                              decimals: 0),
                          style: GoogleFonts.cairo(
                            color: isMin
                                ? AppTheme.success
                                : Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                            fontSize: 11,
                            fontWeight: isMin
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : Text('—',
                        style: GoogleFonts.cairo(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
                            fontSize: 14)),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── صف الإجمالي ──────────────────────────────────────────
  Widget _buildTotalRow(BuildContext context) {
    final totals = quotes.map((q) => q.total).toList();
    final minTotal = totals.reduce((a, b) => a < b ? a : b);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(AppLocalizations.of(context)!.cmpTotal,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
          ),
          ...quotes.map((q) {
            final isMin = q.total == minTotal;
            return Expanded(
              flex: 2,
              child: Center(
                child: Text(
                  CurrencyConverter.format(
                      amount: q.total, currency: currency, decimals: 0),
                  style: GoogleFonts.cairo(
                    color: isMin ? AppTheme.success : Theme.of(context).colorScheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── مقارنة التقييمات ─────────────────────────────────────
  Widget _buildRatingComparison(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08)),
      ),
      child: Column(
        children: quotes.map((q) {
          final rating = q.rating;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 90,
                  child: Text(q.supplierName,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          fontSize: 11),
                      overflow: TextOverflow.ellipsis),
                ),
                Expanded(
                  child: rating != null
                      ? Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                color: Colors.amber, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              rating.avgOverall.toStringAsFixed(1),
                              style: GoogleFonts.cairo(
                                  color: Colors.amber,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '(${rating.totalReviews} ${AppLocalizations.of(context)!.mktReview})',
                              style: GoogleFonts.cairo(
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                                  fontSize: 10),
                            ),
                          ],
                        )
                      : Text(AppLocalizations.of(context)!.cmpNoRatings,
                          style: GoogleFonts.cairo(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                              fontSize: 11)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── مقارنة التوصيل ───────────────────────────────────────
  Widget _buildDeliveryComparison(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08)),
      ),
      child: Column(
        children: quotes.map((q) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 90,
                  child: Text(q.supplierName,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          fontSize: 11),
                      overflow: TextOverflow.ellipsis),
                ),
                Icon(
                  q.includesDelivery
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: q.includesDelivery
                      ? AppTheme.success
                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  q.includesDelivery
                      ? AppLocalizations.of(context)!.cmpFreeDelivery(q.freeDeliveryKm.toInt().toString())
                      : AppLocalizations.of(context)!.cmpNoDelivery,
                  style: GoogleFonts.cairo(
                      color: q.includesDelivery
                          ? AppTheme.success
                          : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                      fontSize: 12),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

