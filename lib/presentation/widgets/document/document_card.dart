import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';
import '../common/tag_chip.dart';
import 'document_type_icon.dart';

/// List-style document card used in dashboard and library
class DocumentCard extends StatelessWidget {
  final DocumentEntity document;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const DocumentCard({
    super.key,
    required this.document,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 0.5),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            // Type icon
            DocumentTypeIcon(type: document.fileType),
            const SizedBox(width: 14),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + bookmark
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          document.title,
                          style: AppTextStyles.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (document.isBookmarked)
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: Icon(
                            Icons.bookmark_rounded,
                            color: AppColors.accentOrange,
                            size: 16,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),

                  // Type badge + size + date
                  Row(
                    children: [
                      DocumentTypeBadge(type: document.fileType),
                      const SizedBox(width: 8),
                      Text(
                        document.fileSizeFormatted,
                        style: AppTextStyles.bodySmall,
                      ),
                      const Spacer(),
                      Text(
                        AppDateUtils.formatSmart(document.uploadedAt),
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),

                  // Tags row
                  if (document.tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 22,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: document.tags.take(3).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, i) => TagChip(
                          label: document.tags[i],
                          isSelected: false,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textTertiary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
