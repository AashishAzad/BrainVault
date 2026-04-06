import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/validators.dart';
import '../../presentation/blocs/auth/auth_bloc.dart';
import '../../presentation/widgets/common/animated_gradient_border.dart';
import '../../presentation/widgets/common/app_button.dart';
import '../../presentation/widgets/common/app_snackbar.dart';
import '../../presentation/widgets/common/app_text_field.dart';
import '../dashboard/dashboard_page.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Login
  final _loginEmailCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();
  final _loginFormKey = GlobalKey<FormState>();
  bool _loginPasswordVisible = false;

  // Signup
  final _signupNameCtrl = TextEditingController();
  final _signupEmailCtrl = TextEditingController();
  final _signupPasswordCtrl = TextEditingController();
  final _signupConfirmCtrl = TextEditingController();
  final _signupFormKey = GlobalKey<FormState>();
  bool _signupPasswordVisible = false;
  bool _signupConfirmVisible = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _signupNameCtrl.dispose();
    _signupEmailCtrl.dispose();
    _signupPasswordCtrl.dispose();
    _signupConfirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Authenticated) {
          Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => DashboardPage(user: state.user),
          ));
        } else if (state is AuthError) {
          AppSnackbar.showError(context, state.message);
        } else if (state is PasswordResetSent) {
          AppSnackbar.showSuccess(
              context, 'Password reset email sent!');
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: Stack(
          children: [
            // Background orbs
            Positioned(
              top: -100,
              right: -80,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withOpacity(0.07),
                ),
              ),
            ),
            Positioned(
              bottom: -60,
              left: -60,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withOpacity(0.06),
                ),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),
                    _buildLogo(),
                    const SizedBox(height: 36),
                    _buildTabBar(),
                    const SizedBox(height: 28),
                    _buildTabContent(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 54,
          height: 54,
          child: AnimatedGradientBorder(
            borderRadius: 16,
            borderWidth: 1.5,
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: AppColors.primaryGradient,
              ),
              child: const Center(
                child: Text(
                  'B',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),

        const SizedBox(height: 22),

        Text('BrainVault', style: AppTextStyles.headlineLarge)
            .animate()
            .fadeIn(delay: 100.ms)
            .slideX(begin: -0.1, end: 0),

        const SizedBox(height: 6),

        Text(
          'Your AI-powered knowledge base',
          style: AppTextStyles.bodyMedium,
        ).animate().fadeIn(delay: 180.ms),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.bgTertiary,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(11),
          boxShadow: AppColors.primaryShadow,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(3),
        dividerColor: Colors.transparent,
        labelStyle: AppTextStyles.labelLarge,
        unselectedLabelStyle: AppTextStyles.labelLarge,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textTertiary,
        tabs: const [Tab(text: 'Login'), Tab(text: 'Sign Up')],
      ),
    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildTabContent() {
    return SizedBox(
      height: 600,
      child: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [_buildLoginForm(), _buildSignupForm()],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            controller: _loginEmailCtrl,
            label: 'Email',
            hint: 'your@email.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.email_outlined,
            textInputAction: TextInputAction.next,
            validator: AppValidators.email,
          ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 16),

          AppTextField(
            controller: _loginPasswordCtrl,
            label: 'Password',
            hint: '••••••••',
            obscureText: !_loginPasswordVisible,
            prefixIcon: Icons.lock_outline_rounded,
            suffixIcon: _loginPasswordVisible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            onSuffixTap: () => setState(
                    () => _loginPasswordVisible = !_loginPasswordVisible),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _handleLogin(),
            validator: AppValidators.password,
          ).animate().fadeIn(delay: 360.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 10),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showForgotPassword,
              child: Text(
                'Forgot Password?',
                style: AppTextStyles.labelMedium
                    .copyWith(color: AppColors.primary),
              ),
            ),
          ).animate().fadeIn(delay: 400.ms),

          const SizedBox(height: 20),

          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) => AppButton(
              label: 'Login',
              isLoading: state is AuthLoading,
              onPressed: _handleLogin,
              gradient: AppColors.primaryGradient,
            ),
          ).animate().fadeIn(delay: 440.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 24),
          _buildDivider(),
          const SizedBox(height: 24),
          _buildGoogleButton(),
        ],
      ),
    );
  }

  Widget _buildSignupForm() {
    return Form(
      key: _signupFormKey,
      child: Column(
        children: [
          AppTextField(
            controller: _signupNameCtrl,
            label: 'Full Name',
            hint: 'John Doe',
            prefixIcon: Icons.person_outline_rounded,
            textInputAction: TextInputAction.next,
            validator: AppValidators.name,
          ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 14),

          AppTextField(
            controller: _signupEmailCtrl,
            label: 'Email',
            hint: 'your@email.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.email_outlined,
            textInputAction: TextInputAction.next,
            validator: AppValidators.email,
          ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 14),

          AppTextField(
            controller: _signupPasswordCtrl,
            label: 'Password',
            hint: 'Min 8 characters',
            obscureText: !_signupPasswordVisible,
            prefixIcon: Icons.lock_outline_rounded,
            suffixIcon: _signupPasswordVisible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            onSuffixTap: () => setState(
                    () => _signupPasswordVisible = !_signupPasswordVisible),
            textInputAction: TextInputAction.next,
            validator: AppValidators.password,
          ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 14),

          AppTextField(
            controller: _signupConfirmCtrl,
            label: 'Confirm Password',
            hint: '••••••••',
            obscureText: !_signupConfirmVisible,
            prefixIcon: Icons.lock_outline_rounded,
            suffixIcon: _signupConfirmVisible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            onSuffixTap: () => setState(
                    () => _signupConfirmVisible = !_signupConfirmVisible),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _handleSignup(),
            validator: (v) => AppValidators.confirmPassword(
                v, _signupPasswordCtrl.text),
          ).animate().fadeIn(delay: 450.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 24),

          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) => AppButton(
              label: 'Create Account',
              isLoading: state is AuthLoading,
              onPressed: _handleSignup,
              gradient: AppColors.primaryGradient,
            ),
          ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2, end: 0),

          const SizedBox(height: 24),
          _buildDivider(),
          const SizedBox(height: 24),
          _buildGoogleButton(),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('or', style: AppTextStyles.labelSmall),
        ),
        const Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) => SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: state is AuthLoading
              ? null
              : () => context
              .read<AuthBloc>()
              .add(const SignInWithGoogleEvent()),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Google logo
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(colors: [
                    Color(0xFF4285F4),
                    Color(0xFF34A853),
                    Color(0xFFFBBC05),
                    Color(0xFFEA4335),
                    Color(0xFF4285F4),
                  ]),
                ),
                child: const Center(
                  child: Text('G',
                      style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                ),
              ),
              const SizedBox(width: 12),
              Text('Continue with Google',
                  style: AppTextStyles.labelLarge
                      .copyWith(color: AppColors.textPrimary)),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: 540.ms).slideY(begin: 0.2, end: 0);
  }

  void _handleLogin() {
    if (!_loginFormKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(LoginWithEmailEvent(
      email: _loginEmailCtrl.text.trim(),
      password: _loginPasswordCtrl.text,
    ));
  }

  void _handleSignup() {
    if (!_signupFormKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(SignupWithEmailEvent(
      name: _signupNameCtrl.text.trim(),
      email: _signupEmailCtrl.text.trim(),
      password: _signupPasswordCtrl.text,
    ));
  }

  void _showForgotPassword() {
    final emailCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: const BoxDecoration(
            color: AppColors.bgElevated,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
                top: BorderSide(color: AppColors.border, width: 0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reset Password',
                  style: AppTextStyles.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Enter your email and we\'ll send a reset link.',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 22),
              AppTextField(
                controller: emailCtrl,
                label: 'Email',
                hint: 'your@email.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.email_outlined,
              ),
              const SizedBox(height: 22),
              AppButton(
                label: 'Send Reset Link',
                onPressed: () {
                  Navigator.pop(ctx);
                  context.read<AuthBloc>().add(
                      ForgotPasswordEvent(emailCtrl.text.trim()));
                },
                gradient: AppColors.primaryGradient,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}