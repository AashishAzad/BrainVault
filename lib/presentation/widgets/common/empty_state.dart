import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import 'app_button.dart';

/// Reusable empty state with icon, title, subtitle, and optional CTA button
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? buttonLabel;
  final VoidCallback? onButtonTap;
  final Color? iconColor;
  final double iconSize;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.buttonLabel,
    this.onButtonTap,
    this.iconColor,
    this.iconSize = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon container
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: (iconColor ?? AppColors.textTertiary).withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: (iconColor ?? AppColors.textTertiary).withOpacity(0.15),
                  width: 0.5,
                ),
              ),
              child: Icon(
                icon,
                size: iconSize,
                color: iconColor ?? AppColors.textTertiary,
              ),
            )
                .animate()
                .scale(duration: 400.ms, curve: Curves.easeOutBack)
                .fadeIn(),

            const SizedBox(height: 24),

            Text(
              title,
              style: AppTextStyles.headlineSmall,
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2, end: 0),

            if (subtitle != null) ...[
              const SizedBox(height: 10),
              Text(
                subtitle!,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 180.ms),
            ],

            if (buttonLabel != null && onButtonTap != null) ...[
              const SizedBox(height: 32),
              SizedBox(
                width: 200,
                child: AppButton(
                  label: buttonLabel!,
                  onPressed: onButtonTap,
                  gradient: AppColors.primaryGradient,
                  height: 48,
                ),
              ).animate().fadeIn(delay: 260.ms).slideY(begin: 0.3, end: 0),
            ],
          ],
        ),
      ),
    );
  }
}
