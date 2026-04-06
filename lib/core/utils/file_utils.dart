import 'dart:io';
import '../constants/app_constants.dart';

class FileUtils {
  FileUtils._();

  /// Detect DocumentType from file extension
  static DocumentType detectType(String filePath) {
    final ext = filePath.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return DocumentType.pdf;
      case 'doc':
      case 'docx':
        return DocumentType.docx;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'webp':
      case 'gif':
        return DocumentType.image;
      case 'txt':
      case 'md':
        return DocumentType.note;
      default:
        return DocumentType.unknown;
    }
  }

  /// Format bytes to human-readable string
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Get file size in bytes from File object
  static Future<int> getFileSize(File file) async {
    try {
      return await file.length();
    } catch (_) {
      return 0;
    }
  }

  /// Get file name without extension
  static String getFileName(String filePath) {
    final fullName = filePath.split('/').last;
    final dotIndex = fullName.lastIndexOf('.');
    return dotIndex != -1 ? fullName.substring(0, dotIndex) : fullName;
  }

  /// Get file extension (without dot)
  static String getExtension(String filePath) {
    final parts = filePath.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : '';
  }

  /// Check if file is a supported document
  static bool isSupported(String filePath) {
    const supported = [
      'pdf', 'doc', 'docx',
      'png', 'jpg', 'jpeg', 'webp',
      'txt', 'md'
    ];
    return supported.contains(getExtension(filePath));
  }

  /// Get MIME type string
  static String getMimeType(DocumentType type) {
    switch (type) {
      case DocumentType.pdf:
        return 'application/pdf';
      case DocumentType.docx:
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case DocumentType.image:
        return 'image/*';
      case DocumentType.note:
        return 'text/plain';
      default:
        return '*/*';
    }
  }
}