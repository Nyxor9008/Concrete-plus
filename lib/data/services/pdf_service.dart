// ============================================================
// pdf_service.dart
// خدمة توليد تقارير PDF احترافية لنتائج حسابات الخرسانة
// يستخدم: package:pdf و package:printing
// ============================================================

import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/calculation_result.dart';
import '../models/structural_element.dart';
import '../models/concrete_grade.dart';
import '../models/reinforcement_level.dart';

class PdfService {
  // ألوان ثيم التطبيق بصيغة PDF
  static const _colorDark = PdfColor.fromInt(0xFF0D1117);
  static const _colorPrimary = PdfColor.fromInt(0xFF1E2A3A);
  static const _colorAccent = PdfColor.fromInt(0xFFE8A020);
  static const _colorSuccess = PdfColor.fromInt(0xFF2E7D32);
  static const _colorText = PdfColor.fromInt(0xFF1A1A2E);
  static const _colorGray = PdfColor.fromInt(0xFF6B7280);
  static const _colorLightBg = PdfColor.fromInt(0xFFF8F9FA);
  static const _colorBorder = PdfColor.fromInt(0xFFE5E7EB);

  // ── توليد ملف PDF كـ Bytes ──────────────────────────────
  static Future<Uint8List> generateReport(CalculationResult result) async {
    final doc = pw.Document();
    final now = DateTime.now();

    // تحميل الخطوط العربية
    final fontRegular = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: pw.TextDirection.rtl,
        build: (context) => [
          // ── رأسية التقرير (Header) ──────────────────────
          _buildHeader(fontBold, fontRegular, result, now),
          pw.SizedBox(height: 20),

          // ── بيانات المشروع ───────────────────────────────
          _buildProjectInfo(fontBold, fontRegular, result),
          pw.SizedBox(height: 16),

          // ── جدول الكميات ─────────────────────────────────
          _buildQuantitiesTable(fontBold, fontRegular, result),
          pw.SizedBox(height: 16),

          // ── الأبعاد المُدخلة ──────────────────────────────
          if (result.dimensions.isNotEmpty) ...[
            _buildDimensionsSection(fontBold, fontRegular, result),
            pw.SizedBox(height: 16),
          ],

          // ── ملاحظات وتذييل ───────────────────────────────
          _buildFooter(fontRegular, result, now),
        ],
      ),
    );

    return doc.save();
  }

  // ── رأسية التقرير ────────────────────────────────────────
  static pw.Widget _buildHeader(
    pw.Font fontBold,
    pw.Font fontRegular,
    CalculationResult result,
    DateTime now,
  ) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [_colorDark, _colorPrimary],
          begin: pw.Alignment.topRight,
          end: pw.Alignment.bottomLeft,
        ),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      padding: const pw.EdgeInsets.all(20),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          // معلومات التقرير
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'تقرير حساب الخرسانة',
                style: pw.TextStyle(
                  font: fontBold,
                  fontSize: 20,
                  color: PdfColors.white,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                result.projectName,
                style: pw.TextStyle(
                  font: fontRegular,
                  fontSize: 13,
                  color: _colorAccent,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'التاريخ: ${_formatDate(now)}',
                style: pw.TextStyle(
                  font: fontRegular,
                  fontSize: 10,
                  color: const PdfColor.fromInt(0x99FFFFFF),
                ),
                textDirection: pw.TextDirection.rtl,
              ),
            ],
          ),

          // شعار + اسم التطبيق
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: pw.BoxDecoration(
                  color: _colorAccent,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  'Tiez',
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 22,
                    color: PdfColors.white,
                    letterSpacing: 2,
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'منصة المقاولات الذكية',
                style: pw.TextStyle(
                  font: fontRegular,
                  fontSize: 9,
                  color: const PdfColor.fromInt(0x8AFFFFFF),
                ),
                textDirection: pw.TextDirection.rtl,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── بيانات المشروع ────────────────────────────────────────
  static pw.Widget _buildProjectInfo(
    pw.Font fontBold,
    pw.Font fontRegular,
    CalculationResult result,
  ) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: _colorLightBg,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _colorBorder),
      ),
      padding: const pw.EdgeInsets.all(16),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          _sectionTitle('بيانات المشروع', fontBold),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              _infoCard(fontBold, fontRegular, 'العنصر الإنشائي',
                  _elementLabel(result.elementType)),
              pw.SizedBox(width: 10),
              _infoCard(fontBold, fontRegular, 'درجة الخرسانة',
                  _gradeLabel(result.concreteGrade)),
              pw.SizedBox(width: 10),
              _infoCard(fontBold, fontRegular, 'نسبة التسليح',
                  _reinforcementLabel(result.reinforcementLevel)),
            ],
          ),
        ],
      ),
    );
  }

  // ── جدول الكميات ──────────────────────────────────────────
  static pw.Widget _buildQuantitiesTable(
    pw.Font fontBold,
    pw.Font fontRegular,
    CalculationResult result,
  ) {
    final q = result.quantities;

    final rows = [
      ['الخرسانة (صافي)', '${q.concreteVolume}', 'م³', '🏗️'],
      ['الخرسانة (+ 5% هدر)', '${q.concreteWithWaste}', 'م³', '🏗️'],
      ['الأسمنت', '${q.cementKg.toStringAsFixed(1)}', 'كجم', '🏭'],
      ['الأسمنت (أكياس 50 كجم)', '${q.cementBags.ceil()}', 'كيس', '📦'],
      ['الرمل', '${q.sandKg.toStringAsFixed(1)}', 'كجم', '⛱️'],
      ['الرمل (حجم)', '${q.sandM3.toStringAsFixed(3)}', 'م³', '⛱️'],
      ['الحصى', '${q.gravelKg.toStringAsFixed(1)}', 'كجم', '🪨'],
      ['الحصى (حجم)', '${q.gravelM3.toStringAsFixed(3)}', 'م³', '🪨'],
      ['الماء', '${q.waterLitres.toStringAsFixed(1)}', 'لتر', '💧'],
      ['الحديد', '${q.steelKg.toStringAsFixed(1)}', 'كجم', '🔩'],
      ['الحديد (أطنان)', '${q.steelTons.toStringAsFixed(3)}', 'طن', '🔩'],
    ];

    return pw.Container(
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _colorBorder),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          // عنوان الجدول
          pw.Container(
            width: double.infinity,
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: pw.BoxDecoration(
              color: _colorPrimary,
              borderRadius: const pw.BorderRadius.only(
                topRight: pw.Radius.circular(10),
                topLeft: pw.Radius.circular(10),
              ),
            ),
            child: pw.Text(
              'جدول الكميات المطلوبة',
              style: pw.TextStyle(
                font: fontBold,
                fontSize: 13,
                color: PdfColors.white,
              ),
              textDirection: pw.TextDirection.rtl,
            ),
          ),

          // رأسية الجدول
          pw.Container(
            color: _colorAccent,
            padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text('المادة',
                      style: pw.TextStyle(
                          font: fontBold, fontSize: 11, color: PdfColors.white),
                      textDirection: pw.TextDirection.rtl),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Center(
                    child: pw.Text('الكمية',
                        style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 11,
                            color: PdfColors.white),
                        textDirection: pw.TextDirection.rtl),
                  ),
                ),
                pw.Expanded(
                  child: pw.Center(
                    child: pw.Text('الوحدة',
                        style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 11,
                            color: PdfColors.white),
                        textDirection: pw.TextDirection.rtl),
                  ),
                ),
              ],
            ),
          ),

          // صفوف الجدول
          ...rows.asMap().entries.map((entry) {
            final i = entry.key;
            final row = entry.value;
            final isEven = i % 2 == 0;

            return pw.Container(
              color: isEven ? _colorLightBg : PdfColors.white,
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(row[0],
                        style: pw.TextStyle(
                            font: fontRegular, fontSize: 10, color: _colorText),
                        textDirection: pw.TextDirection.rtl),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Center(
                      child: pw.Text(row[1],
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 11,
                            color: _colorSuccess,
                          )),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Center(
                      child: pw.Text(row[2],
                          style: pw.TextStyle(
                              font: fontRegular,
                              fontSize: 10,
                              color: _colorGray),
                          textDirection: pw.TextDirection.rtl),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── الأبعاد المُدخلة ──────────────────────────────────────
  static pw.Widget _buildDimensionsSection(
    pw.Font fontBold,
    pw.Font fontRegular,
    CalculationResult result,
  ) {
    final dimLabels = {
      'length': 'الطول',
      'width': 'العرض',
      'height': 'الارتفاع',
      'thickness': 'السماكة',
      'radius': 'نصف القطر',
      'diameter': 'القطر',
      'count': 'العدد',
    };

    return pw.Container(
      decoration: pw.BoxDecoration(
        color: _colorLightBg,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _colorBorder),
      ),
      padding: const pw.EdgeInsets.all(16),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          _sectionTitle('الأبعاد المُدخلة', fontBold),
          pw.SizedBox(height: 10),
          pw.Wrap(
            spacing: 10,
            runSpacing: 8,
            children: result.dimensions.entries.map((e) {
              final label = dimLabels[e.key] ?? e.key;
              final unit = e.key == 'count' ? '' : ' م';
              return pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _colorBorder),
                ),
                child: pw.Text(
                  '$label: ${e.value}$unit',
                  style: pw.TextStyle(
                      font: fontBold, fontSize: 10, color: _colorText),
                  textDirection: pw.TextDirection.rtl,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── تذييل التقرير ─────────────────────────────────────────
  static pw.Widget _buildFooter(
    pw.Font fontRegular,
    CalculationResult result,
    DateTime now,
  ) {
    return pw.Column(
      children: [
        pw.Divider(color: _colorBorder),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'tiez — منصة المقاولات الذكية © ${now.year}',
              style: pw.TextStyle(
                  font: fontRegular, fontSize: 8, color: _colorGray),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'المرجع: ${result.referenceCode}',
                  style: pw.TextStyle(
                      font: fontRegular, fontSize: 8, color: _colorGray),
                  textDirection: pw.TextDirection.rtl,
                ),
                pw.Text(
                  'رقم التقرير: ${result.id ?? _generateRefNum(now)}',
                  style: pw.TextStyle(
                      font: fontRegular, fontSize: 8, color: _colorGray),
                  textDirection: pw.TextDirection.rtl,
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: const PdfColor.fromInt(0xFFFFF3E0),
            borderRadius: pw.BorderRadius.circular(6),
            border: pw.Border.all(color: const PdfColor.fromInt(0xFFFFB74D)),
          ),
          child: pw.Text(
            '⚠️ تنبيه: هذا التقرير للأغراض الهندسية التقديرية فقط. '
            'يُنصح بمراجعة مهندس متخصص قبل التنفيذ الفعلي.',
            style: pw.TextStyle(
              font: fontRegular,
              fontSize: 9,
              color: const PdfColor.fromInt(0xFF7B3F00),
            ),
            textDirection: pw.TextDirection.rtl,
          ),
        ),
      ],
    );
  }

  // ── مشاركة / طباعة / حفظ PDF ────────────────────────────
  static Future<void> shareReport(CalculationResult result) async {
    final bytes = await generateReport(result);
    await Printing.sharePdf(
      bytes: bytes,
      filename:
          'tiez_report_${result.projectName}_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  // ── فتح معاينة PDF (للطباعة) ────────────────────────────
  static Future<void> printReport(CalculationResult result) async {
    final bytes = await generateReport(result);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  // ── مساعدات ──────────────────────────────────────────────
  static pw.Widget _sectionTitle(String title, pw.Font fontBold) {
    return pw.Row(
      children: [
        pw.Expanded(child: pw.Divider(color: _colorBorder)),
        pw.SizedBox(width: 8),
        pw.Text(title,
            style: pw.TextStyle(
                font: fontBold, fontSize: 12, color: _colorPrimary),
            textDirection: pw.TextDirection.rtl),
        pw.SizedBox(width: 8),
        pw.Container(
            width: 4,
            height: 4,
            decoration: pw.BoxDecoration(
                color: _colorAccent, shape: pw.BoxShape.circle)),
      ],
    );
  }

  static pw.Widget _infoCard(
    pw.Font fontBold,
    pw.Font fontRegular,
    String label,
    String value,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: _colorBorder),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(value,
                style: pw.TextStyle(
                    font: fontBold, fontSize: 12, color: _colorPrimary),
                textDirection: pw.TextDirection.rtl),
            pw.SizedBox(height: 2),
            pw.Text(label,
                style: pw.TextStyle(
                    font: fontRegular, fontSize: 9, color: _colorGray),
                textDirection: pw.TextDirection.rtl),
          ],
        ),
      ),
    );
  }

  static String _elementLabel(ElementType t) {
    const m = {
      'slab': 'بلاطة',
      'beam': 'كمرة',
      'column': 'عمود',
      'footing': 'قاعدة',
      'wall': 'جدار',
      'stair': 'درج',
    };
    return m[t.name] ?? t.name;
  }

  static String _gradeLabel(ConcreteGrade g) {
    return g.name.toUpperCase().replaceFirst('c', 'C');
  }

  static String _reinforcementLabel(ReinforcementLevel r) {
    const m = {
      'light': 'خفيف',
      'moderate': 'متوسط',
      'heavy': 'ثقيل',
    };
    return m[r.name] ?? r.name;
  }

  static String _formatDate(DateTime dt) {
    final months = [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر'
    ];
    return '${dt.day} ${months[dt.month]} ${dt.year}  —  ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }

  static String _generateRefNum(DateTime dt) {
    return 'TZ-${dt.year}${dt.month.toString().padLeft(2, '0')}${dt.day.toString().padLeft(2, '0')}-${dt.millisecondsSinceEpoch % 10000}';
  }
}
