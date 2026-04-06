import 'package:brainvault/core/constants/app_colors.dart';
import 'package:brainvault/core/constants/app_text_styles.dart';
import 'package:brainvault/presentation/widgets/common/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../auth/auth_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _bgController;
  int _currentPage = 0;

  static const _pages = [
    _OnboardingData(
      icon: Icons.folder_special_rounded,
      title: 'Organize Your Knowledge',
      description:
      'Store notes, PDFs, and documents in one intelligent space. Tag, search and access everything instantly.',
      gradientColors: [AppColors.primary, AppColors.primaryLight],
      bgColor: AppColors.primary,
    ),
    _OnboardingData(
      icon: Icons.upload_file_rounded,
      title: 'Upload Any Document',
      description:
      'PDF, DOCX, images — BrainVault handles them all. Convert, merge, and annotate with ease.',
      gradientColors: [AppColors.accent, AppColors.accentGreen],
      bgColor: AppColors.accent,
    ),
    _OnboardingData(
      icon: Icons.auto_awesome_rounded,
      title: 'Chat With Your Docs',
      description:
      'Ask questions, get summaries, find anything. Your AI assistant knows every document you\'ve stored.',
      gradientColors: [AppColors.accentPink, AppColors.primary],
      bgColor: AppColors.accentPink,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _goToAuth();
    }
  }

  void _goToAuth() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const AuthPage(),
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          // Animated background glow
          AnimatedPositioned(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            top: -80,
            left: _currentPage == 0
                ? -60
                : _currentPage == 1
                ? MediaQuery.of(context).size.width / 2 - 100
                : MediaQuery.of(context).size.width - 140,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _pages[_currentPage].bgColor.withOpacity(0.12),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Skip button
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 12, 16, 0),
                    child: TextButton(
                      onPressed: _goToAuth,
                      child: Text(
                        'Skip',
                        style: AppTextStyles.labelLarge
                            .copyWith(color: AppColors.textTertiary),
                      ),
                    ),
                  ),
                ),

                // Page view
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (i) =>
                        setState(() => _currentPage = i),
                    itemCount: _pages.length,
                    itemBuilder: (_, i) =>
                        _OnboardingSlide(data: _pages[i]),
                  ),
                ),

                // Bottom controls
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 16, 32, 40),
                  child: Column(
                    children: [
                      // Dot indicators
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _pages.length,
                              (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin:
                            const EdgeInsets.symmetric(horizontal: 4),
                            width: i == _currentPage ? 28 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              gradient: i == _currentPage
                                  ? LinearGradient(
                                colors: _pages[_currentPage]
                                    .gradientColors,
                              )
                                  : null,
                              color: i == _currentPage
                                  ? null
                                  : AppColors.textTertiary
                                  .withOpacity(0.4),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Next / Get Started button
                      AppButton(
                        label: _currentPage == _pages.length - 1
                            ? 'Get Started'
                            : 'Continue',
                        onPressed: _next,
                        gradient: LinearGradient(
                          colors: _pages[_currentPage].gradientColors,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Single onboarding slide ────────────────────────────────────────────────────
class _OnboardingSlide extends StatelessWidget {
  final _OnboardingData data;
  const _OnboardingSlide({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon box
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: data.gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(
                  color: data.gradientColors.first.withOpacity(0.35),
                  blurRadius: 40,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Icon(data.icon, size: 56, color: Colors.white),
          )
              .animate()
              .scale(
            duration: 600.ms,
            curve: Curves.elasticOut,
          )
              .fadeIn(duration: 400.ms),

          const SizedBox(height: 52),

          Text(
            data.title,
            style: AppTextStyles.headlineLarge,
            textAlign: TextAlign.center,
          )
              .animate()
              .fadeIn(delay: 150.ms, duration: 400.ms)
              .slideY(begin: 0.3, end: 0, delay: 150.ms),

          const SizedBox(height: 18),

          Text(
            data.description,
            style: AppTextStyles.bodyMedium.copyWith(height: 1.75),
            textAlign: TextAlign.center,
          )
              .animate()
              .fadeIn(delay: 250.ms, duration: 400.ms)
              .slideY(begin: 0.3, end: 0, delay: 250.ms),
        ],
      ),
    );
  }
}

// ── Data class ─────────────────────────────────────────────────────────────────
class _OnboardingData {
  final IconData icon;
  final String title;
  final String description;
  final List<Color> gradientColors;
  final Color bgColor;

  const _OnboardingData({
    required this.icon,
    required this.title,
    required this.description,
    required this.gradientColors,
    required this.bgColor,
  });
}
