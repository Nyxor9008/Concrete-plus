// ============================================================
// marketplace_screen.dart
// شاشة السوق — يرى فيها المستخدم أسعار الموردين لكمياته المحسوبة
// تدعم التصفية والترتيب وتبديل العملات
// ============================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tiez/data/models/supplier_product.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/calculation_result.dart';
import '../../data/models/currency.dart';
import '../../data/models/price_quote.dart';
import '../../data/services/quote_service.dart';
import '../../data/services/notification_service.dart';
import 'supplier_detail_screen.dart';
import 'comparison_screen.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MarketplaceScreen extends StatefulWidget {
  // الكميات المحسوبة من CalcScreen تُمرَّر هنا مباشرة
  final MaterialQuantities quantities;

  const MarketplaceScreen({super.key, required this.quantities});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  final _quoteService = QuoteService();

  List<PriceQuote> _allQuotes      = [];
  List<PriceQuote> _filteredQuotes = [];
  final List<PriceQuote> _selectedForComparison = [];
  final Map<String, double> _lastTotalBySupplier = {};

  AppCurrency     _displayCurrency = AppCurrency.sar;
  QuoteSortOption _sortOption      = QuoteSortOption.lowestTotal;
  bool   _loading      = true;
  String _searchQuery  = '';

  StreamSubscription? _quotesSub;

  @override
  void initState() {
    super.initState();

    // الاشتراك في Stream — يستقبل التحديثات تلقائياً
    _quotesSub = _quoteService.quotesStream.listen((quotes) {
      if (!mounted) return;

      // إشعار عند تغيير الأسعار
      for (final q in quotes) {
        final prev = _lastTotalBySupplier[q.supplierId];
        if (prev != null && prev != q.total) {
          NotificationService().showPriceUpdateNotification(
            supplierName: q.supplierName,
            materialName: 'الأسعار الإجمالية',
          );
        }
        _lastTotalBySupplier[q.supplierId] = q.total;
      }

      setState(() {
        _allQuotes = quotes;
        _loading   = false;
        _applyFilters();
      });
    });

    // تهيئة من الكاش — فورية بدون انتظار Firebase
    _quoteService.initialize(
      quantities:      widget.quantities,
      displayCurrency: _displayCurrency,
    );
  }

  // ✅ Pull to Refresh — يُعيد بناء الأسعار من الكاش المحدَّث
  Future<void> _onRefresh() async {
    _quoteService.changeCurrency(widget.quantities, _displayCurrency);
    await Future.delayed(const Duration(seconds: 1));
  }

  @override
  void dispose() {
    _quotesSub?.cancel();
    _quoteService.dispose();
    super.dispose();
  }

  // ── تطبيق الترتيب والبحث على القائمة ─────────────────────
  void _applyFilters() {
    var result = sortQuotes(List.from(_allQuotes), _sortOption);
    if (_searchQuery.isNotEmpty) {
      result = result
          .where((q) => q.supplierName
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()))
          .toList();
    }
    setState(() => _filteredQuotes = result);
  }

  // ── تبديل تحديد مورد للمقارنة ────────────────────────────
  void _toggleComparison(PriceQuote quote) {
    setState(() {
      if (_selectedForComparison.contains(quote)) {
        _selectedForComparison.remove(quote);
      } else if (_selectedForComparison.length < 3) {
        _selectedForComparison.add(quote);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(AppLocalizations.of(context)!.mktMaxCompare, style: GoogleFonts.cairo()),
          backgroundColor: AppTheme.primary,
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildFiltersBar(),
              Expanded(
                child: _loading
                    ? _buildLoadingState()
                    : _filteredQuotes.isEmpty
                        ? _buildEmptyState()
                        : _buildQuotesList(),
              ),
            ],
          ),
        ),
        // زر المقارنة يظهر فقط عند اختيار مورد أو أكثر
        floatingActionButton: _selectedForComparison.length >= 2
            ? FloatingActionButton.extended(
                backgroundColor: AppTheme.accent,
                onPressed: _navigateToComparison,
                icon: const Icon(Icons.compare_arrows_rounded,
                    color: Colors.white),
                label: Text(
                  AppLocalizations.of(context)!.mktCompareN(_selectedForComparison.length.toString()),
                  style: GoogleFonts.cairo(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
              )
            : null,
      );
  }

  // ── الترويسة ─────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          // زر الرجوع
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context)!.mktTitle,
                    style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    )),
                Text(
                  AppLocalizations.of(context)!.mktQuotesAvailable(_allQuotes.length.toString()),
                  style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // اختيار العملة
          _buildCurrencySelector(),
        ],
      ),
    );
  }

  // ── اختيار العملة (أيقونات صغيرة) ───────────────────────
  Widget _buildCurrencySelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: AppCurrency.values.map((c) {
          final isSelected = _displayCurrency == c;
          return GestureDetector(
            onTap: () {
              setState(() => _displayCurrency = c);
              // ✅ من الكاش فوراً — بدون Firebase
              _quoteService.changeCurrency(widget.quantities, c);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.accent.withOpacity(0.2)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: isSelected
                    ? Border.all(color: AppTheme.accent.withOpacity(0.5))
                    : null,
              ),
              child: Text(
                c.code,
                style: GoogleFonts.cairo(
                  color: isSelected ? AppTheme.accent : Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── شريط التصفية والترتيب ─────────────────────────────────
  Widget _buildFiltersBar() {
    return Column(
      children: [
        // حقل البحث
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: TextField(
            onChanged: (v) {
              _searchQuery = v;
              _applyFilters();
            },
            style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context)!.mktSearchSupplier,
              hintStyle: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
              filled: true,
              fillColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.06),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.accent),
              ),
            ),
          ),
        ),
        // خيارات الترتيب (قائمة أفقية قابلة للتمرير)
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: QuoteSortOption.values.map((opt) {
              final isSelected = _sortOption == opt;
              return GestureDetector(
                onTap: () {
                  setState(() => _sortOption = opt);
                  _applyFilters();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(left: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.accent.withOpacity(0.15)
                        : Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.accent
                          : Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                    ),
                  ),
                  child: Text(
                    opt.label,
                    style: GoogleFonts.cairo(
                      color: isSelected
                          ? AppTheme.accent
                          : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  // ── قائمة عروض الأسعار ───────────────────────────────────
  Widget _buildQuotesList() {
    final cheapestTotal = _filteredQuotes
        .map((q) => q.total)
        .reduce((a, b) => a < b ? a : b);

    // ✅ اسحب للأسفل لتحديث الأسعار
    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: AppTheme.accent,
      backgroundColor: Theme.of(context).cardColor,
      displacement: 40,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        itemCount: _filteredQuotes.length,
        itemBuilder: (_, i) {
          final quote      = _filteredQuotes[i];
          final isCheapest = quote.total == cheapestTotal;
          final isSelected = _selectedForComparison.contains(quote);
          return _buildQuoteCard(
            quote:      quote,
            rank:       i + 1,
            isCheapest: isCheapest,
            isSelected: isSelected,
          );
        },
      ),
    );
  }

  // ── بطاقة عرض سعر مورد واحد ──────────────────────────────
  Widget _buildQuoteCard({
    required PriceQuote quote,
    required int rank,
    required bool isCheapest,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SupplierDetailScreen(
              quote: quote, quantities: widget.quantities),
        ),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.accent.withOpacity(0.1)
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppTheme.accent
                : isCheapest
                    ? AppTheme.success.withOpacity(0.5)
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
            width: isSelected || isCheapest ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // ── الصف العلوي: الرتبة + اسم المورد + الإجمالي ────
              Row(
                children: [
                  // رقم الترتيب
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: rank == 1
                          ? AppTheme.accent.withOpacity(0.2)
                          : Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '#$rank',
                        style: GoogleFonts.cairo(
                          color: rank == 1
                              ? AppTheme.accent
                              : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // اسم المورد + شارة الأرخص
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                quote.supplierName,
                                style: GoogleFonts.cairo(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isCheapest) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.success.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: AppTheme.success
                                          .withOpacity(0.4)),
                                ),
                                child: Text(
                                  '✅ ${AppLocalizations.of(context)!.mktCheapest.replaceAll('✅ ', '')}',
                                  style: GoogleFonts.cairo(
                                    color: AppTheme.success,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        // التقييم
                        if (quote.reviewCount > 0)
                          Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  color: Colors.amber, size: 14),
                              const SizedBox(width: 2),
                              Text(
                                '${quote.overallRating.toStringAsFixed(1)} (${quote.reviewCount} ${AppLocalizations.of(context)!.mktReview})',
                                style: GoogleFonts.cairo(
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            AppLocalizations.of(context)!.mktNoReviews,
                            style: GoogleFonts.cairo(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // الإجمالي
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        CurrencyConverter.format(
                            amount: quote.total,
                            currency: quote.currency),
                        style: GoogleFonts.cairo(
                          color: isCheapest
                              ? AppTheme.success
                              : AppTheme.accent,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        quote.includesVAT ? AppLocalizations.of(context)!.mktInclVat : AppLocalizations.of(context)!.mktExclVat,
                        style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 12),
              // فاصل
              Divider(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.06), height: 1),
              const SizedBox(height: 12),

              // ✅ سطر التحديثات — يظهر فقط إذا كانت هناك مواد محدَّثة
              Builder(builder: (context) {
                final updatedItems = quote.items
                    .where((item) => item.isRecentlyChanged)
                    .toList();
                if (updatedItems.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...updatedItems.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.circle,
                              size: 6, color: Colors.blue),
                          const SizedBox(width: 6),
                          Text(
                            item.materialType.label,
                            style: GoogleFonts.cairo(
                              color: Colors.blue.shade300,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '— ${item.formattedUpdateDate}',
                            style: GoogleFonts.cairo(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    )),
                    const SizedBox(height: 8),
                  ],
                );
              }),

              // ── الصف السفلي: بنود المواد + زر المقارنة ─────────
              Row(
                children: [
                  // ✅ أيقونات المواد — الشارة تظهر فقط على المواد المحدَّثة
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: quote.items.take(5).map((item) {
                        // هل هذه المادة تغيّرت خلال آخر 24 ساعة؟
                        final changed = item.isRecentlyChanged;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // أيقونة المادة
                            Tooltip(
                              message: changed
                                  ? '${item.materialType.label}\n'
                                    '${CurrencyConverter.format(amount: item.totalCost, currency: item.currency)}\n'
                                    '📅 ${item.formattedUpdateDate}'
                                  : '${item.materialType.label}: '
                                    '${CurrencyConverter.format(amount: item.totalCost, currency: item.currency)}',
                              child: Icon(
                                item.materialType.icon,
                                // ✅ لون أزرق فقط للمادة المحدَّثة
                                color: changed
                                    ? Colors.blue.shade300
                                    : item.materialType.color.withOpacity(0.7),
                                size: 18,
                              ),
                            ),
                            // ✅ نقطة زرقاء صغيرة فوق الأيقونة — فقط للمحدَّثة
                            if (changed)
                              Positioned(
                                top: -3,
                                right: -3,
                                child: Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Colors.blue,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                  // زر إضافة للمقارنة
                  GestureDetector(
                    onTap: () => _toggleComparison(quote),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.accent.withOpacity(0.2)
                            : Theme.of(context).colorScheme.onSurface.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.accent
                              : Theme.of(context).colorScheme.onSurface.withOpacity(0.15),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected
                                ? Icons.check_rounded
                                : Icons.add_rounded,
                            color: isSelected
                                ? AppTheme.accent
                                : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isSelected ? AppLocalizations.of(context)!.mktSelected : AppLocalizations.of(context)!.mktCompare,
                            style: GoogleFonts.cairo(
                              color: isSelected
                                  ? AppTheme.accent
                                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── حالة التحميل ─────────────────────────────────────────
  Widget _buildLoadingState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(color: AppTheme.accent),
        const SizedBox(height: 20),
        Text(
          AppLocalizations.of(context)!.mktLoading,
          style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 14),
        ),
      ],
    );
  }

  // ── حالة عدم وجود موردين ─────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.store_mall_directory_outlined,
              size: 72, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2)),
          const SizedBox(height: 16),
          Text(AppLocalizations.of(context)!.mktNoQuotes,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 16)),
          const SizedBox(height: 8),
          Text(AppLocalizations.of(context)!.mktNoSupplierPrices,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), fontSize: 13)),
        ],
      ),
    );
  }

  // ── الانتقال لشاشة المقارنة ───────────────────────────────
  void _navigateToComparison() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ComparisonScreen(
          quotes: _selectedForComparison,
          currency: _displayCurrency,
        ),
      ),
    );
  }
}

