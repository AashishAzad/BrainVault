import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';

/// Horizontal scrollable row of info chips for DocumentDetailPage
class DocumentStatsRow extends StatelessWidget {
  final DocumentEntity document;

  const DocumentStatsRow({super.key, required this.document});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _StatChip(
            icon: Icons.calendar_today_outlined,
            label: AppDateUtils.formatDate(document.uploadedAt),
          ),
          const SizedBox(width: 8),
          _StatChip(
            icon: Icons.storage_outlined,
            label: document.fileSizeFormatted,
          ),
          if (document.pageCount > 0) ...[
            const SizedBox(width: 8),
            _StatChip(
              icon: Icons.auto_stories_outlined,
              label: '${document.pageCount} pages',
            ),
          ],
          if (document.aiSummary != null) ...[
            const SizedBox(width: 8),
            _StatChip(
              icon: Icons.auto_awesome_outlined,
              label: 'AI Summary',
              highlighted: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;

  const _StatChip({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.primary.withOpacity(0.12)
            : AppColors.bgTertiary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted ? AppColors.primary.withOpacity(0.3) : AppColors.border,
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: highlighted ? AppColors.primary : AppColors.textTertiary,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: highlighted ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
