// ============================================================
// onboarding_screen.dart — Premium Animated Onboarding
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Design Tokens (Matches App Theme) ─────────────────────
const _darkBlue = Color(0xFF0D47A1);
const _mediumBlue = Color(0xFF1565C0);
const _lightBlue = Color(0xFF42A5F5);
const _accentBlue = Color(0xFF64B5F6);

const _bgColorDark = Color(0xFF0A0E1A);
const _cardColorDark = Color(0xFF111827);
const _bgColorLight = Color(0xFFF0F4FA);
const _cardColorLight = Colors.white;

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  static const _onboardingKey = 'onboarding_completed';

  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_onboardingKey) ?? false);
  }

  static Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  // Advanced Animations Controller
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Animation<Offset> _titleSlide;
  late Animation<double> _titleFade;
  late Animation<Offset> _subSlide;
  late Animation<double> _subFade;
  late Animation<Offset> _descSlide;
  late Animation<double> _descFade;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _animController.forward();
  }

  void _setupAnimations() {
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnim = CurvedAnimation(
        parent: _animController, 
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut));

    _titleSlide = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _animController,
            curve: const Interval(0.1, 0.5, curve: Curves.easeOutCubic)));
    _titleFade = CurvedAnimation(
        parent: _animController, curve: const Interval(0.1, 0.5, curve: Curves.easeIn));

    _subSlide = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _animController,
            curve: const Interval(0.2, 0.6, curve: Curves.easeOutCubic)));
    _subFade = CurvedAnimation(
        parent: _animController, curve: const Interval(0.2, 0.6, curve: Curves.easeIn));

    _descSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _animController,
            curve: const Interval(0.3, 0.7, curve: Curves.easeOutCubic)));
    _descFade = CurvedAnimation(
        parent: _animController, curve: const Interval(0.3, 0.7, curve: Curves.easeIn));
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _animController.reset();
    _animController.forward();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 600),
        curve: Curves.fastOutSlowIn,
      );
    } else {
      _finish();
    }
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 600),
      curve: Curves.fastOutSlowIn,
    );
  }

  void _finish() {
    OnboardingScreen.markCompleted();
    widget.onComplete();
  }

  @override
  void dispose() {
    _animController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // Consistent Blue Brand Theme for all pages
  final List<_OnboardingPageData> _pages = const [
    _OnboardingPageData(
      icon: Icons.domain_rounded,
      title: 'مرحباً بك في خرسانة بلس',
      subtitle: 'منصتك الذكية لإدارة المقاولات',
      description: 'منصة متكاملة تربط بين أصحاب المشاريع والموردين بكل سهولة وسرعة. اكتشف كيف يمكننا مساعدتك في إنجاز مشاريعك بكفاءة عالية.',
      features: [
        _FeatureItem(icon: Icons.speed_rounded, text: 'سريع وفعال'),
        _FeatureItem(icon: Icons.security_rounded, text: 'آمن وموثوق'),
        _FeatureItem(icon: Icons.support_agent_rounded, text: 'دعم متواصل'),
      ],
      gradientColors: [_darkBlue, _lightBlue],
    ),
    _OnboardingPageData(
      icon: Icons.person_outline_rounded,
      title: 'كمستخدم',
      subtitle: 'اطلب واحصل على أفضل العروض',
      description: 'أنشئ طلبك وحدد التفاصيل، وسيصل طلبك مباشرة للموردين المناسبين. قارن العروض واختر الأنسب لك.',
      features: [
        _FeatureItem(icon: Icons.send_rounded, text: 'أرسل طلباتك بسهولة'),
        _FeatureItem(icon: Icons.compare_arrows_rounded, text: 'قارن بين العروض'),
        _FeatureItem(icon: Icons.star_rounded, text: 'قيّم الموردين'),
      ],
      gradientColors: [_mediumBlue, _accentBlue],
    ),
    _OnboardingPageData(
      icon: Icons.local_shipping_outlined,
      title: 'كمورد',
      subtitle: 'اعرض خدماتك ونمّي أعمالك',
      description: 'سجّل كمورد واستقبل الطلبات المناسبة لتخصصك. قدّم عروض أسعارك وتواصل مباشرة مع العملاء.',
      features: [
        _FeatureItem(icon: Icons.inbox_rounded, text: 'استقبل الطلبات'),
        _FeatureItem(icon: Icons.attach_money_rounded, text: 'قدّم عروض أسعارك'),
        _FeatureItem(icon: Icons.trending_up_rounded, text: 'نمّي سمعتك'),
      ],
      gradientColors: [Color(0xFF0A3D91), _lightBlue],
    ),
    _OnboardingPageData(
      icon: Icons.how_to_vote_rounded,
      title: 'نظام التقييم',
      subtitle: 'شفافية وموثوقية',
      description: 'قيّم تجربتك بعد كل طلب. نظام التقييم الشفاف يضمن جودة الخدمات ويحفز الموردين على تقديم الأفضل دائماً.',
      features: [
        _FeatureItem(icon: Icons.thumb_up_rounded, text: 'تقييم بعد كل خدمة'),
        _FeatureItem(icon: Icons.visibility_rounded, text: 'تقييمات واضحة للجميع'),
        _FeatureItem(icon: Icons.emoji_events_rounded, text: 'تحفيز على التميز'),
      ],
      gradientColors: [_darkBlue, _accentBlue],
    ),
    _OnboardingPageData(
      icon: Icons.notifications_active_rounded,
      title: 'إشعارات فورية',
      subtitle: 'لا تفوّت أي تحديث',
      description: 'احصل على إشعارات فورية عند وصول عروض جديدة، تحديث حالة الطلب، أو رسائل من الطرف الآخر. كن على اطلاع دائم.',
      features: [
        _FeatureItem(icon: Icons.campaign_rounded, text: 'عروض أسعار جديدة'),
        _FeatureItem(icon: Icons.track_changes_rounded, text: 'تتبع حالة الطلب'),
        _FeatureItem(icon: Icons.chat_rounded, text: 'رسائل وتواصل مباشر'),
      ],
      gradientColors: [_mediumBlue, _lightBlue],
    ),
    _OnboardingPageData(
      icon: Icons.verified_user_rounded,
      title: 'مراجعة وحماية',
      subtitle: 'حسابك في أمان',
      description: 'نراجع جميع حسابات الموردين قبل تفعيلها لضمان جدية التعامل. بياناتك مشفرة ومحمية بأعلى معايير الأمان.',
      features: [
        _FeatureItem(icon: Icons.fact_check_rounded, text: 'مراجعة الحسابات'),
        _FeatureItem(icon: Icons.lock_rounded, text: 'تشفير البيانات'),
        _FeatureItem(icon: Icons.shield_rounded, text: 'حماية الخصوصية'),
      ],
      gradientColors: [_darkBlue, Color(0xFF64B5F6)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? _bgColorDark : _bgColorLight;
    final cardColor = isDark ? _cardColorDark : _cardColorLight;
    final textColor = isDark ? Colors.white : const Color(0xFF1A2332);
    final textSecondary = isDark ? const Color(0xFF8899AA) : const Color(0xFF5D6B7A);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar ────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Skip
                  TextButton(
                    onPressed: _finish,
                    child: Text(
                      'تخطي',
                      style: GoogleFonts.cairo(
                        color: _lightBlue,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  // Progress dots
                  Row(
                    children: List.generate(_pages.length, (index) {
                      final isActive = index == _currentPage;
                      return GestureDetector(
                        onTap: () => _goToPage(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOutBack,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isActive ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            gradient: isActive 
                                ? const LinearGradient(colors: [_darkBlue, _lightBlue])
                                : null,
                            color: isActive ? null : (isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                  // Page counter
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? _cardColorDark : cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _lightBlue.withOpacity(0.3)),
                    ),
                    child: Text(
                      '${_currentPage + 1}/${_pages.length}',
                      style: GoogleFonts.cairo(
                        color: _lightBlue,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Page View ──────────────────────────────────
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: _onPageChanged,
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  // If it's not the current page being animated, show an empty box
                  // to allow the animation on the active page to stand out.
                  if (index != _currentPage) return const SizedBox.shrink();
                  
                  return _buildPageContent(page, isDark, cardColor, textColor, textSecondary);
                },
              ),
            ),

            // ── Bottom Button ──────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  // Main action button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: _buildAnimatedButton(),
                  ),
                  const SizedBox(height: 12),
                  // Back button (except first page)
                  if (_currentPage > 0)
                    TextButton.icon(
                      onPressed: () => _pageController.previousPage(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.fastOutSlowIn,
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: Text(
                        'السابق',
                        style: GoogleFonts.cairo(
                          color: textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 48), // Padding equivalent
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedButton() {
    final isLast = _currentPage == _pages.length - 1;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.85 + (0.15 * value),
          child: child,
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: _darkBlue.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _nextPage,
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_darkBlue, _mediumBlue, _lightBlue],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isLast ? 'ابدأ الآن' : 'التالي',
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return ScaleTransition(scale: animation, child: child);
                  },
                  child: Icon(
                    isLast ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded,
                    key: ValueKey(isLast),
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageContent(
    _OnboardingPageData page,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color textSecondary,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 10),

          // ── Animated Icon Circle ─────────────────────
          ScaleTransition(
            scale: _scaleAnim,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: page.gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(color: _lightBlue.withOpacity(0.3), width: 3),
                boxShadow: [
                  BoxShadow(
                    color: page.gradientColors.first.withOpacity(0.4),
                    blurRadius: 35,
                    spreadRadius: 5,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Icon(
                page.icon,
                size: 60,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 32),

          // ── Title ───────────────────────────────────
          FadeTransition(
            opacity: _titleFade,
            child: SlideTransition(
              position: _titleSlide,
              child: Text(
                page.title,
                style: GoogleFonts.cairo(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 6),

          // ── Subtitle ────────────────────────────────
          FadeTransition(
            opacity: _subFade,
            child: SlideTransition(
              position: _subSlide,
              child: Text(
                page.subtitle,
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _lightBlue,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 22),

          // ── Description Card ────────────────────────
          FadeTransition(
            opacity: _descFade,
            child: SlideTransition(
              position: _descSlide,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isDark ? _lightBlue : _darkBlue).withOpacity(isDark ? 0.08 : 0.05),
                      blurRadius: 25,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Text(
                  page.description,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                    height: 1.8,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Feature Cards (Staggered Animation) ───────
          ...page.features.asMap().entries.map((entry) {
            final i = entry.key;
            final feature = entry.value;

            // Compute staggered offsets for features
            final double startDelay = 0.4 + (i * 0.15); // Stagger by 150ms
            final double endDelay = startDelay + 0.4;
            
            final featureSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
              .animate(CurvedAnimation(
                  parent: _animController,
                  curve: Interval(startDelay.clamp(0.0, 1.0), endDelay.clamp(0.0, 1.0), curve: Curves.easeOutCubic)));
                  
            final featureFade = CurvedAnimation(
                  parent: _animController, 
                  curve: Interval(startDelay.clamp(0.0, 1.0), endDelay.clamp(0.0, 1.0), curve: Curves.easeIn));

            return FadeTransition(
              opacity: featureFade,
              child: SlideTransition(
                position: featureSlide,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: i < page.features.length - 1 ? 12 : 0,
                  ),
                  child: _buildFeatureCard(feature, page.gradientColors, isDark, cardColor, textColor),
                ),
              ),
            );
          }),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(
    _FeatureItem feature,
    List<Color> gradientColors,
    bool isDark,
    Color cardColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: gradientColors.first.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(feature.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              feature.text,
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: gradientColors.last.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              color: gradientColors.first,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPageData {
  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  final List<_FeatureItem> features;
  final List<Color> gradientColors;

  const _OnboardingPageData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.features,
    required this.gradientColors,
  });
}

class _FeatureItem {
  final IconData icon;
  final String text;

  const _FeatureItem({required this.icon, required this.text});
}
