import 'package:cloud_firestore/cloud_firestore.dart';
// ✅ Import enums from ONE place only — app_constants
import '../../core/constants/app_constants.dart';
import '../../domain/entities/entities.dart';

// ── User Model ─────────────────────────────────────────────────────────────────
class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.name,
    required super.email,
    super.photoUrl,
    required super.createdAt,
    super.totalDocuments,
    super.totalStorageBytes,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      photoUrl: data['photoUrl'],
      createdAt:
      (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalDocuments: data['totalDocuments'] ?? 0,
      totalStorageBytes: data['totalStorageBytes'] ?? 0,
    );
  }

  factory UserModel.fromFirebaseUser({
    required String uid,
    required String name,
    required String email,
    String? photoUrl,
  }) {
    return UserModel(
      uid: uid,
      name: name,
      email: email,
      photoUrl: photoUrl,
      createdAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'totalDocuments': totalDocuments,
      'totalStorageBytes': totalStorageBytes,
    };
  }
}

// ── Document Model ─────────────────────────────────────────────────────────────
class DocumentModel extends DocumentEntity {
  const DocumentModel({
    required super.id,
    required super.userId,
    required super.title,
    super.description,
    required super.fileUrl,
    super.cloudinaryPublicId,
    required super.fileType,
    required super.fileSizeBytes,
    super.pageCount,
    super.tags,
    super.isBookmarked,
    super.aiSummary,
    super.thumbnailUrl,
    super.localPath,
    required super.uploadedAt,
    required super.lastAccessedAt,
  });

  factory DocumentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DocumentModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'],
      fileUrl: data['fileUrl'] ?? '',
      cloudinaryPublicId: data['cloudinaryPublicId'],
      // ✅ FIX: use _parseFileType which uses app_constants DocumentType
      fileType: _parseFileType(data['fileType']),
      fileSizeBytes: data['fileSizeBytes'] ?? 0,
      pageCount: data['pageCount'] ?? 0,
      tags: List<String>.from(data['tags'] ?? []),
      isBookmarked: data['isBookmarked'] ?? false,
      aiSummary: data['aiSummary'],
      thumbnailUrl: data['thumbnailUrl'],
      localPath: data['localPath'],
      uploadedAt:
      (data['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastAccessedAt:
      (data['lastAccessedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// ✅ Create a DocumentModel from a DocumentEntity (for updates)
  factory DocumentModel.fromEntity(DocumentEntity entity) {
    return DocumentModel(
      id: entity.id,
      userId: entity.userId,
      title: entity.title,
      description: entity.description,
      fileUrl: entity.fileUrl,
      cloudinaryPublicId: entity.cloudinaryPublicId,
      fileType: entity.fileType,
      fileSizeBytes: entity.fileSizeBytes,
      pageCount: entity.pageCount,
      tags: entity.tags,
      isBookmarked: entity.isBookmarked,
      aiSummary: entity.aiSummary,
      thumbnailUrl: entity.thumbnailUrl,
      localPath: entity.localPath,
      uploadedAt: entity.uploadedAt,
      lastAccessedAt: entity.lastAccessedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'fileUrl': fileUrl,
      'cloudinaryPublicId': cloudinaryPublicId,
      'fileType': fileType.name,
      'fileSizeBytes': fileSizeBytes,
      'pageCount': pageCount,
      'tags': tags,
      'isBookmarked': isBookmarked,
      'aiSummary': aiSummary,
      'thumbnailUrl': thumbnailUrl,
      'localPath': localPath,
      'uploadedAt': FieldValue.serverTimestamp(),
      'lastAccessedAt': FieldValue.serverTimestamp(),
    };
  }

  static DocumentType _parseFileType(String? type) {
    switch (type) {
      case 'pdf':
        return DocumentType.pdf;
      case 'docx':
        return DocumentType.docx;
      case 'image':
        return DocumentType.image;
      case 'note':
        return DocumentType.note;
      case 'link':
        return DocumentType.link;
      default:
        return DocumentType.unknown;
    }
  }
}

// ── Tag Model ──────────────────────────────────────────────────────────────────
class TagModel extends TagEntity {
  const TagModel({
    required super.id,
    required super.name,
    required super.colorHex,
    super.documentCount,
  });

  factory TagModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TagModel(
      id: doc.id,
      name: data['name'] ?? '',
      colorHex: data['colorHex'] ?? '#6C63FF',
      documentCount: data['documentCount'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'colorHex': colorHex,
      'documentCount': documentCount,
    };
  }
}

// ── Chat Message Model ─────────────────────────────────────────────────────────
class ChatMessageModel extends ChatMessageEntity {
  const ChatMessageModel({
    required super.id,
    required super.role,
    required super.content,
    required super.timestamp,
    super.isLoading,
  });

  factory ChatMessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessageModel(
      id: doc.id,
      // ✅ FIX: MessageRole from app_constants (single source)
      role: data['role'] == 'user' ? MessageRole.user : MessageRole.ai,
      content: data['content'] ?? '',
      timestamp:
      (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'role': role.name,
      'content': content,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}

// ── App Config Model ───────────────────────────────────────────────────────────
class AppConfigModel extends AppConfigEntity {
  const AppConfigModel({
    required super.geminiApiKey,
    required super.cloudinaryCloudName,
    required super.cloudinaryUploadPreset,
  });

  factory AppConfigModel.fromFirestore({
    required Map<String, dynamic> geminiData,
    required Map<String, dynamic> cloudinaryData,
  }) {
    return AppConfigModel(
      geminiApiKey: geminiData['api_key'] ?? '',
      cloudinaryCloudName: cloudinaryData['cloud_name'] ?? '',
      cloudinaryUploadPreset: cloudinaryData['upload_preset'] ?? '',
    );
  }
}
