// ── Strings ────────────────────────────────────────────────────────────────────
class AppStrings {
  AppStrings._();
  static const String appName = 'BrainVault';
  static const String appTagline = 'YOUR KNOWLEDGE. AMPLIFIED.';
}

// ── Dimensions ─────────────────────────────────────────────────────────────────
class AppDimensions {
  AppDimensions._();
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 24.0;
  static const double paddingXL = 32.0;
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;
  static const double buttonHeight = 52.0;
  static const double bottomNavHeight = 64.0;
}

// ── Enums ── SINGLE SOURCE OF TRUTH ───────────────────────────────────────────
// These are defined here and re-exported. Import ONLY from app_constants.dart
// Never import from entities.dart for these enums.

enum DocumentType { pdf, docx, image, note, link, unknown }

enum SortOrder { recentFirst, oldestFirst, nameAZ, sizeDesc }

enum ViewMode { list, grid }

enum MessageRole { user, ai }

enum UploadStatus { idle, uploading, success, failure }

enum AuthStatus { initial, authenticated, unauthenticated, loading, error }