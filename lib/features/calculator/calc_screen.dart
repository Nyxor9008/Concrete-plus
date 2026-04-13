//شاشة ادخال الابعاد

// ============================================================
// calc_screen.dart
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/concrete_grade.dart';
import '../../data/models/structural_element.dart';
import '../../data/models/reinforcement_level.dart';
import '../../data/models/calculation_result.dart';
import '../../data/services/concrete_calculator.dart';
import '../../data/services/project_service.dart';
import '../../providers/auth_provider.dart';
import 'result_screen.dart';

class CalcScreen extends StatefulWidget {
  const CalcScreen({super.key});

  @override
  State<CalcScreen> createState() => _CalcScreenState();
}

class _CalcScreenState extends State<CalcScreen> with TickerProviderStateMixin {
  // ── State ─────────────────────────────────────────────────────
  int _step = 0; // 0=element, 1=grade, 2=dimensions, 3=reinforcement
  ElementType? _selectedElement;
  ConcreteGrade _selectedGrade = ConcreteGrade.C25;
  ReinforcementLevel _selectedReinforcement = ReinforcementLevel.medium;
  final Map<String, TextEditingController> _controllers = {};
  final _formKey = GlobalKey<FormState>();
  bool _calculating = false;

  late final AnimationController _stepAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _stepAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _stepAnim, curve: Curves.easeOut);
    _stepAnim.forward();
  }

  @override
  void dispose() {
    _stepAnim.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _nextStep() {
    _stepAnim.reset();
    setState(() => _step++);
    _stepAnim.forward();
  }

  void _prevStep() {
    _stepAnim.reset();
    setState(() => _step--);
    _stepAnim.forward();
  }

  void _onElementSelected(ElementType type) {
    // Reset controllers for new element
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    for (final field in type.requiredFields) {
      _controllers[field.name] = TextEditingController();
    }
    setState(() => _selectedElement = type);
    Future.delayed(const Duration(milliseconds: 200), _nextStep);
  }

  // Future<void> _calculate() async {
  //   if (!_formKey.currentState!.validate()) return;
  //   setState(() => _calculating = true);

  //   final dimensions = <String, double>{};
  //   for (final entry in _controllers.entries) {
  //     dimensions[entry.key] =
  //         double.tryParse(entry.value.text.trim()) ?? 0;
  //   }

  //   final quantities = ConcreteCalculator.calculate(
  //     elementType: _selectedElement!,
  //     dimensions: dimensions,
  //     grade: _selectedGrade,
  //     reinforcement: _selectedReinforcement,
  //   );

  //   final user =
  //       Provider.of<AuthProvider>(context, listen: false).user!;

  //   final result = CalculationResult(
  //     userId: user.uid,
  //     projectName:
  //         '${_selectedElement!.label} — ${_selectedGrade.label}',
  //     elementType: _selectedElement!,
  //     concreteGrade: _selectedGrade,
  //     reinforcementLevel: _selectedReinforcement,
  //     dimensions: dimensions,
  //     quantities: quantities,
  //     createdAt: DateTime.now(),
  //     referenceCode: 'ACI 211.1 / ACI 318-19',
  //   );

  //   // Save to Firestore
  //   final saved = await ProjectService().saveProject(result);

  //   if (!mounted) return;
  //   setState(() => _calculating = false);

  //   Navigator.push(
  //     context,
  //     MaterialPageRoute(
  //       builder: (_) => ResultScreen(result: saved),
  //     ),
  //   );
  // }
  Future<void> _calculate() async {
    debugPrint('--- _calculate: started ---');
    if (_selectedElement == null) {
      debugPrint('--- _calculate: _selectedElement == null (early) ---');
      setState(() => _calculating = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text('خطأ: لم يتم اختيار نوع العنصر', style: GoogleFonts.cairo()),
        backgroundColor: AppTheme.error,
      ));
      return;
    }
    
    setState(() => _calculating = true);

    try {
      final dimensions = <String, double>{};
      for (final entry in _controllers.entries) {
        dimensions[entry.key] = double.tryParse(entry.value.text.trim()) ?? 0;
      }
      debugPrint('--- _calculate: dimensions = '
          '${dimensions.toString()}');
      if (_selectedElement == null) {
        debugPrint('--- _calculate: _selectedElement == null (inside try) ---');
        setState(() => _calculating = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('حدث خطأ: لم يتم اختيار نوع العنصر بشكل صحيح',
              style: GoogleFonts.cairo()),
          backgroundColor: AppTheme.error,
        ));
        return;
      }
      final quantities = ConcreteCalculator.calculate(
        elementType: _selectedElement!,
        dimensions: dimensions,
        grade: _selectedGrade,
        reinforcement: _selectedReinforcement,
      );
      debugPrint('--- _calculate: quantities calculated ---');
      final user = Provider.of<AuthProvider>(context, listen: false).user;
      if (user == null) {
        debugPrint('--- _calculate: user == null ---');
        setState(() => _calculating = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('حدث خطأ: المستخدم غير مسجل الدخول',
              style: GoogleFonts.cairo()),
          backgroundColor: AppTheme.error,
        ));
        return;
      }
      final result = CalculationResult(
        userId: user.uid,
        projectName: '${_selectedElement!.label} — ${_selectedGrade.label}',
        elementType: _selectedElement!,
        concreteGrade: _selectedGrade,
        reinforcementLevel: _selectedReinforcement,
        dimensions: dimensions,
        quantities: quantities,
        createdAt: DateTime.now(),
        referenceCode: 'ACI 211.1 / ACI 318-19',
      );
      debugPrint('--- _calculate: CalculationResult created ---');
      CalculationResult saved = result;
      try {
        saved = await ProjectService().saveProject(result);
        debugPrint('--- _calculate: ProjectService.saveProject success ---');
      } catch (e) {
        debugPrint('Firestore save failed: $e');
      }
      if (!mounted) {
        debugPrint('--- _calculate: not mounted after save ---');
        return;
      }
      setState(() => _calculating = false);

      debugPrint('--- _calculate: navigating to ResultScreen ---');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(result: saved),
        ),
      );
      debugPrint('--- _calculate: navigation done ---');
    } catch (e) {
      debugPrint('--- _calculate: exception: $e ---');
      if (!mounted) return;
      setState(() => _calculating = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'حدث خطأ غير متوقع أثناء الحساب. يرجى التأكد من جميع الخيارات والمحاولة مرة أخرى.',
            style: GoogleFonts.cairo()),
        backgroundColor: AppTheme.error,
      ));
    }
    debugPrint('--- _calculate: finished ---');
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildStepIndicator(),
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: _buildCurrentStep(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          if (_step > 0)
            GestureDetector(
              onTap: _prevStep,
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
            )
          else
            const SizedBox(width: 40),
          const Spacer(),
          Column(
            children: [
              Text(
                'حاسبة الخرسانة',
                style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'ACI 211.1 / ACI 318-19',
                style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const Spacer(),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  // ── Step Indicator ────────────────────────────────────────────
  Widget _buildStepIndicator() {
    final steps = ['العنصر', 'الخرسانة', 'الأبعاد', 'التسليح'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: List.generate(steps.length, (i) {
          final isActive = i == _step;
          final isDone = i < _step;
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDone || isActive
                              ? AppTheme.accent
                              : Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        steps[i],
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: isActive
                              ? AppTheme.accent
                              : isDone
                                  ? Theme.of(context).colorScheme.onSurface.withOpacity(0.6)
                                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < steps.length - 1) const SizedBox(width: 8),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ── Current Step ──────────────────────────────────────────────
  Widget _buildCurrentStep() {
    switch (_step) {
      case 0:
        return _buildElementStep();
      case 1:
        return _buildGradeStep();
      case 2:
        return _buildDimensionsStep();
      case 3:
        return _buildReinforcementStep();
      default:
        return const SizedBox();
    }
  }

  // ── Step 0: Element Selection ─────────────────────────────────
  Widget _buildElementStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('اختر العنصر الإنشائي',
              style: GoogleFonts.cairo(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 2),
          Text('حدد نوع العنصر لبدء الحساب',
              style: GoogleFonts.cairo(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                fontSize: 12,
              )),
          const SizedBox(height: 12),
          ...ElementCategory.values.map((cat) => _buildCategorySection(cat)),
        ],
      ),
    );
  }

  Widget _buildCategorySection(ElementCategory cat) {
    final elements =
        ElementType.values.where((e) => e.category == cat).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Text(cat.icon, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(cat.label,
                  style: GoogleFonts.cairo(
                    color: AppTheme.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  )),
            ],
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 6,
          childAspectRatio: 3.2,
          children: elements.map(_buildElementCard).toList(),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildElementCard(ElementType type) {
    final isSelected = _selectedElement == type;
    return GestureDetector(
      onTap: () => _onElementSelected(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.accent.withOpacity(0.15)
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppTheme.accent : Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(type.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                type.label,
                style: GoogleFonts.cairo(
                  color: isSelected ? AppTheme.accent : Theme.of(context).colorScheme.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 1: Concrete Grade ────────────────────────────────────
  Widget _buildGradeStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('نوع الخرسانة',
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('اختر مقاومة الخرسانة المطلوبة',
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 13)),
          const SizedBox(height: 24),
          ...ConcreteGrade.values.map(_buildGradeCard),
          const SizedBox(height: 20),
          _buildNextButton('التالي — الأبعاد', _nextStep),
        ],
      ),
    );
  }

  Widget _buildGradeCard(ConcreteGrade grade) {
    final isSelected = _selectedGrade == grade;
    return GestureDetector(
      onTap: () => setState(() => _selectedGrade = grade),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? grade.color.withOpacity(0.15)
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? grade.color : Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
            width: isSelected ? 1.5 : 1,
          ),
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
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    )),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${grade.fck} MPa',
                      style: GoogleFonts.cairo(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      )),
                  Text(grade.description,
                      style: GoogleFonts.cairo(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                        fontSize: 12,
                      )),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: grade.color, size: 22),
          ],
        ),
      ),
    );
  }

  // ── Step 2: Dimensions ────────────────────────────────────────
  Widget _buildDimensionsStep() {
    if (_selectedElement == null) return const SizedBox();
    final fields = _selectedElement!.requiredFields;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_selectedElement!.label,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('أدخل الأبعاد بالمتر',
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 13)),

            // Recommended grade hint
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppTheme.accent, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'الخرسانة الموصى بها: ${_selectedElement!.recommendedGrade}',
                    style:
                        GoogleFonts.cairo(color: AppTheme.accent, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            ...fields.map((f) => _buildDimensionField(f)),
            const SizedBox(height: 20),
            _buildNextButton('التالي — التسليح', () {
              if (_formKey.currentState!.validate()) {
                _formKey.currentState!.save();//
                _nextStep();
              }
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDimensionField(DimensionField field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(field.label,
              style: GoogleFonts.cairo(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          TextFormField(
            controller: _controllers[field.name],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              hintText: field.hint,
              hintStyle: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2), fontSize: 14),
              filled: true,
              fillColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.06),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppTheme.accent, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.error, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.error, width: 1.5),
              ),
              errorStyle:
                  GoogleFonts.cairo(color: AppTheme.error, fontSize: 11),
              suffixText: field.isCount ? '' : 'م',
              suffixStyle: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 13),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'مطلوب';
              final n = double.tryParse(v.trim());
              if (n == null || n <= 0) return 'أدخل قيمة صحيحة > 0';
              return null;
            },
          ),
        ],
      ),
    );
  }

  // ── Step 3: Reinforcement ─────────────────────────────────────
  Widget _buildReinforcementStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('مستوى التسليح',
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('حسب ACI 318-19',
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 13)),
          const SizedBox(height: 24),
          ...ReinforcementLevel.values.map(_buildReinforcementCard),
          const SizedBox(height: 24),
          _buildCalculateButton(),
        ],
      ),
    );
  }

  Widget _buildReinforcementCard(ReinforcementLevel level) {
    final isSelected = _selectedReinforcement == level;
    final colors = {
      ReinforcementLevel.light: Colors.blue,
      ReinforcementLevel.medium: Colors.amber,
      ReinforcementLevel.heavy: Colors.red,
    };
    final color = colors[level]!;

    return GestureDetector(
      onTap: () => setState(() => _selectedReinforcement = level),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.12)
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(level.icon, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(level.label,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(level.description,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    '${level.steelKgPerM3.toInt()} كجم/م³',
                    style: GoogleFonts.cairo(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: color, size: 24),
          ],
        ),
      ),
    );
  }

  // ── Buttons ───────────────────────────────────────────────────
  Widget _buildNextButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.accent, Color(0xFFFFB347)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppTheme.accent.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              )),
        ),
      ),
    );
  }

  Widget _buildCalculateButton() {
    return GestureDetector(
      onTap: _calculating ? null : _calculate,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A3A5C), Color(0xFF2E5F8A)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.accent.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withOpacity(0.5),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: _calculating
              ? const CircularProgressIndicator(
                  color: AppTheme.accent, strokeWidth: 2)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calculate_rounded,
                        color: AppTheme.accent, size: 22),
                    const SizedBox(width: 10),
                    Text('احسب الكميات',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
        ),
      ),
    );
  }
}

