import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';

/// Selectable / display tag chip
class TagChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool showHash;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final Color? color;

  const TagChip({
    super.key,
    required this.label,
    this.isSelected = false,
    this.showHash = true,
    this.onTap,
    this.onDelete,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.only(
          left: 10,
          right: onDelete != null ? 4 : 10,
          top: 5,
          bottom: 5,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withOpacity(0.18)
              : AppColors.bgTertiary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.border,
            width: isSelected ? 1.2 : 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${showHash ? '#' : ''}$label',
              style: AppTextStyles.tag.copyWith(
                color: isSelected ? activeColor : AppColors.textSecondary,
              ),
            ),
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onDelete,
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: isSelected ? activeColor : AppColors.textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A colored dot badge used inside tag lists
class TagDot extends StatelessWidget {
  final String colorHex;
  final double size;

  const TagDot({super.key, required this.colorHex, this.size = 10});

  @override
  Widget build(BuildContext context) {
    final color = Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
