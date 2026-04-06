import 'package:equatable/equatable.dart';
// ✅ Import enums from ONE single place only
import '../../core/constants/app_constants.dart';

// ── User Entity ────────────────────────────────────────────────────────────────
class UserEntity extends Equatable {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final DateTime createdAt;
  final int totalDocuments;
  final int totalStorageBytes;

  const UserEntity({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.createdAt,
    this.totalDocuments = 0,
    this.totalStorageBytes = 0,
  });

  @override
  List<Object?> get props => [uid, email];

  UserEntity copyWith({
    String? name,
    String? photoUrl,
    int? totalDocuments,
    int? totalStorageBytes,
  }) {
    return UserEntity(
      uid: uid,
      name: name ?? this.name,
      email: email,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
      totalDocuments: totalDocuments ?? this.totalDocuments,
      totalStorageBytes: totalStorageBytes ?? this.totalStorageBytes,
    );
  }
}

// ── Document Entity ────────────────────────────────────────────────────────────
class DocumentEntity extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String fileUrl;
  final String? cloudinaryPublicId;
  final DocumentType fileType;
  final int fileSizeBytes;
  final int pageCount;
  final List<String> tags;
  final bool isBookmarked;
  final String? aiSummary;
  final String? thumbnailUrl;
  final String? localPath;
  final DateTime uploadedAt;
  final DateTime lastAccessedAt;

  const DocumentEntity({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    required this.fileUrl,
    this.cloudinaryPublicId,
    required this.fileType,
    required this.fileSizeBytes,
    this.pageCount = 0,
    this.tags = const [],
    this.isBookmarked = false,
    this.aiSummary,
    this.thumbnailUrl,
    this.localPath,
    required this.uploadedAt,
    required this.lastAccessedAt,
  });

  @override
  List<Object?> get props => [id, userId, fileUrl];

  DocumentEntity copyWith({
    String? title,
    String? description,
    String? fileUrl,
    String? cloudinaryPublicId,
    int? fileSizeBytes,
    int? pageCount,
    List<String>? tags,
    bool? isBookmarked,
    String? aiSummary,
    String? thumbnailUrl,
    String? localPath,
    DateTime? lastAccessedAt,
  }) {
    return DocumentEntity(
      id: id,
      userId: userId,
      title: title ?? this.title,
      description: description ?? this.description,
      fileUrl: fileUrl ?? this.fileUrl,
      cloudinaryPublicId: cloudinaryPublicId ?? this.cloudinaryPublicId,
      fileType: fileType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      pageCount: pageCount ?? this.pageCount,
      tags: tags ?? this.tags,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      aiSummary: aiSummary ?? this.aiSummary,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      localPath: localPath ?? this.localPath,
      uploadedAt: uploadedAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
    );
  }

  String get fileSizeFormatted {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get fileExtension {
    switch (fileType) {
      case DocumentType.pdf:
        return 'PDF';
      case DocumentType.docx:
        return 'DOCX';
      case DocumentType.image:
        return 'IMG';
      case DocumentType.note:
        return 'TXT';
      case DocumentType.link:
        return 'URL';
      default:
        return 'FILE';
    }
  }
}

// ── Tag Entity ─────────────────────────────────────────────────────────────────
class TagEntity extends Equatable {
  final String id;
  final String name;
  final String colorHex;
  final int documentCount;

  const TagEntity({
    required this.id,
    required this.name,
    required this.colorHex,
    this.documentCount = 0,
  });

  @override
  List<Object?> get props => [id, name];

  TagEntity copyWith({String? name, String? colorHex, int? documentCount}) {
    return TagEntity(
      id: id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      documentCount: documentCount ?? this.documentCount,
    );
  }
}

// ── Chat Message Entity ────────────────────────────────────────────────────────
class ChatMessageEntity extends Equatable {
  final String id;
  final MessageRole role;
  final String content;
  final DateTime timestamp;
  final bool isLoading;

  const ChatMessageEntity({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.isLoading = false,
  });

  @override
  List<Object?> get props => [id, role, content, timestamp];

  bool get isUser => role == MessageRole.user;
  bool get isAI => role == MessageRole.ai;

  ChatMessageEntity copyWith({String? content, bool? isLoading}) {
    return ChatMessageEntity(
      id: id,
      role: role,
      content: content ?? this.content,
      timestamp: timestamp,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ── Chat Session Entity ────────────────────────────────────────────────────────
class ChatSessionEntity extends Equatable {
  final String id;
  final String documentId;
  final String documentTitle;
  final List<ChatMessageEntity> messages;
  final DateTime createdAt;

  const ChatSessionEntity({
    required this.id,
    required this.documentId,
    required this.documentTitle,
    this.messages = const [],
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, documentId];
}

// ── App Config Entity ──────────────────────────────────────────────────────────
class AppConfigEntity extends Equatable {
  final String geminiApiKey;
  final String cloudinaryCloudName;
  final String cloudinaryUploadPreset;

  const AppConfigEntity({
    required this.geminiApiKey,
    required this.cloudinaryCloudName,
    required this.cloudinaryUploadPreset,
  });

  @override
  List<Object?> get props => [geminiApiKey, cloudinaryCloudName];
}