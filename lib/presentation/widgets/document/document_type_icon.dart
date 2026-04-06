import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/entities.dart';
import '../../../core/constants/app_constants.dart';

/// Returns the correct icon, color, and label for a DocumentType
class DocTypeConfig {
  final IconData icon;
  final Color color;
  final String label;

  const DocTypeConfig({
    required this.icon,
    required this.color,
    required this.label,
  });

  static DocTypeConfig of(DocumentType type) {
    switch (type) {
      case DocumentType.pdf:
        return const DocTypeConfig(
          icon: Icons.picture_as_pdf_rounded,
          color: AppColors.docPdf,
          label: 'PDF',
        );
      case DocumentType.docx:
        return const DocTypeConfig(
          icon: Icons.description_rounded,
          color: AppColors.docDocx,
          label: 'DOCX',
        );
      case DocumentType.image:
        return const DocTypeConfig(
          icon: Icons.image_rounded,
          color: AppColors.docImage,
          label: 'IMG',
        );
      case DocumentType.note:
        return const DocTypeConfig(
          icon: Icons.notes_rounded,
          color: AppColors.docNote,
          label: 'TXT',
        );
      case DocumentType.link:
        return const DocTypeConfig(
          icon: Icons.link_rounded,
          color: AppColors.docLink,
          label: 'URL',
        );
      default:
        return const DocTypeConfig(
          icon: Icons.insert_drive_file_rounded,
          color: AppColors.textTertiary,
          label: 'FILE',
        );
    }
  }
}

/// Rounded square icon box for document type — used in list & grid cards
class DocumentTypeIcon extends StatelessWidget {
  final DocumentType type;
  final double size;
  final double iconSize;
  final double borderRadius;

  const DocumentTypeIcon({
    super.key,
    required this.type,
    this.size = 52,
    this.iconSize = 26,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final cfg = DocTypeConfig.of(type);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: cfg.color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: cfg.color.withOpacity(0.28), width: 0.5),
      ),
      child: Icon(cfg.icon, color: cfg.color, size: iconSize),
    );
  }
}

/// Small inline badge: "PDF", "DOCX", etc.
class DocumentTypeBadge extends StatelessWidget {
  final DocumentType type;

  const DocumentTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final cfg = DocTypeConfig.of(type);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: cfg.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: cfg.color.withOpacity(0.3)),
      ),
      child: Text(
        cfg.label,
        style: TextStyle(
          fontFamily: 'Sora',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: cfg.color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
