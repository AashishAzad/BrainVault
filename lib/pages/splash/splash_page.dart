import 'dart:math' as math;
import 'package:brainvault/core/constants/app_colors.dart';
import 'package:brainvault/core/constants/app_text_styles.dart';
import 'package:brainvault/presentation/blocs/auth/auth_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../auth/auth_page.dart';
import '../onboarding/onboarding_page.dart';
import '../dashboard/dashboard_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with TickerProviderStateMixin {
  late final AnimationController _orbController;
  late final AnimationController _pulseController;
  late final AnimationController _textController;
  bool _navigationHandled = false;

  @override
  void initState() {
    super.initState();

    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();
  }

  @override
  void dispose() {
    _orbController.dispose();
    _pulseController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<bool> _isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('onboarding_done') ?? false;
    if (!seen) await prefs.setBool('onboarding_done', true);
    return !seen;
  }

  Future<void> _navigate(BuildContext context, AuthState state) async {
    if (_navigationHandled) return;
    _navigationHandled = true;

    // Keep splash long enough for the branded animation without feeling like a second launch screen.
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;

    if (state is Authenticated) {
      Navigator.of(context).pushReplacement(
        _fadeRoute(DashboardPage(user: state.user)),
      );
    } else {
      final firstLaunch = await _isFirstLaunch();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        _fadeRoute(firstLaunch ? const OnboardingPage() : const AuthPage()),
      );
    }
  }

  PageRoute _fadeRoute(Widget page) => PageRouteBuilder(
    pageBuilder: (_, __, ___) => page,
    transitionDuration: const Duration(milliseconds: 600),
    transitionsBuilder: (_, anim, __, child) =>
        FadeTransition(opacity: anim, child: child),
  );

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Authenticated || state is Unauthenticated) {
          _navigate(context, state);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: Stack(
          children: [
            _buildBackground(context),
            _buildContent(),
          ],
        ),
      ),
    );
  }

  Widget _buildBackground(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: _orbController,
      builder: (_, __) => Stack(
        children: [
          // Dot grid background
          CustomPaint(size: size, painter: _DotGridPainter()),

          // Top-left orb
          Positioned(
            left: -80 +
                math.sin(_orbController.value * 2 * math.pi) * 28,
            top: -60 +
                math.cos(_orbController.value * 2 * math.pi) * 20,
            child: _Orb(220, AppColors.primary.withOpacity(0.13)),
          ),

          // Bottom-right orb
          Positioned(
            right: -60 +
                math.cos(_orbController.value * 2 * math.pi) * 24,
            bottom: -40 +
                math.sin(_orbController.value * 2 * math.pi) * 28,
            child: _Orb(260, AppColors.accent.withOpacity(0.10)),
          ),

          // Centre pulse orb
          Positioned(
            left: size.width / 2 - 80,
            top: size.height * 0.3,
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (_, __) => _Orb(
                160 + _pulseController.value * 44,
                AppColors.primary.withOpacity(
                  0.05 + _pulseController.value * 0.04,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Logo mark
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(
                      0.35 + _pulseController.value * 0.2,
                    ),
                    blurRadius: 24 + _pulseController.value * 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'B',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -2,
                  ),
                ),
              ),
            ),
          )
              .animate(controller: _textController)
              .scale(
            begin: const Offset(0.4, 0.4),
            end: const Offset(1.0, 1.0),
            duration: 900.ms,
            curve: Curves.elasticOut,
          )
              .fadeIn(duration: 400.ms),

          const SizedBox(height: 32),

          // Letter-by-letter title
          _buildAnimatedTitle(),

          const SizedBox(height: 10),

          // Tagline
          Text(
            'YOUR KNOWLEDGE. AMPLIFIED.',
            style: AppTextStyles.splashSubtitle,
          )
              .animate(controller: _textController)
              .fadeIn(delay: 950.ms, duration: 500.ms)
              .slideY(begin: 0.3, end: 0, delay: 950.ms),

          const SizedBox(height: 64),

          // Thin progress bar
          _buildProgressBar()
              .animate(controller: _textController)
              .fadeIn(delay: 1100.ms, duration: 400.ms),
        ],
      ),
    );
  }

  Widget _buildAnimatedTitle() {
    const name = 'BrainVault';
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        name.length,
            (i) => Text(name[i], style: AppTextStyles.splashTitle)
            .animate(controller: _textController)
            .fadeIn(
          delay: Duration(milliseconds: 360 + i * 55),
          duration: 350.ms,
        )
            .slideY(
          begin: 0.6,
          end: 0,
          delay: Duration(milliseconds: 360 + i * 55),
          duration: 450.ms,
          curve: Curves.easeOutBack,
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return AnimatedBuilder(
      animation: _orbController,
      builder: (_, __) {
        final progress =
        (_orbController.value * 3.5).clamp(0.0, 1.0);
        return Container(
          width: 52,
          height: 2,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(1),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: progress,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Orb helper ─────────────────────────────────────────────────────────────────
class _Orb extends StatelessWidget {
  final double size;
  final Color color;
  const _Orb(this.size, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(color: color, blurRadius: 80, spreadRadius: 10)
        ],
      ),
    );
  }
}

// ── Dot grid painter ───────────────────────────────────────────────────────────
class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border.withOpacity(0.35)
      ..strokeWidth = 1;
    const step = 34.0;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter _) => false;
}
