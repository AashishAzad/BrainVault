import 'dart:io';
import 'package:dartz/dartz.dart';
import '../entities/entities.dart';
import '../../core/errors/failures.dart';
import '../../core/constants/app_constants.dart';

// ── Auth Repository ────────────────────────────────────────────────────────────
abstract class AuthRepository {
  Stream<UserEntity?> get authStateChanges;

  Future<Either<Failure, UserEntity>> loginWithEmail({
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> signupWithEmail({
    required String name,
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> signInWithGoogle();

  Future<Either<Failure, void>> sendPasswordResetEmail(String email);

  Future<Either<Failure, void>> logout();

  Future<Either<Failure, UserEntity>> getCurrentUser();

  Future<Either<Failure, UserEntity>> updateProfile({
    String? name,
    File? photoFile,
  });
}

// ── Document Repository ────────────────────────────────────────────────────────
abstract class DocumentRepository {
  Stream<List<DocumentEntity>> watchDocuments(String userId);

  Future<Either<Failure, List<DocumentEntity>>> getDocuments(String userId);

  Future<Either<Failure, DocumentEntity>> getDocument({
    required String userId,
    required String documentId,
  });

  Future<Either<Failure, DocumentEntity>> uploadDocument({
    required String userId,
    required File file,
    required String title,
    String? description,
    required List<String> tags,
    required DocumentType fileType,
  });

  Future<Either<Failure, DocumentEntity>> uploadMultipleImagesAsPdf({
    required String userId,
    required List<File> images,
    required String title,
    String? description,
    required List<String> tags,
  });

  Future<Either<Failure, DocumentEntity>> mergePdfs({
    required String userId,
    required List<DocumentEntity> documents,
    required String title,
  });

  Future<Either<Failure, DocumentEntity>> convertDocxToPdf({
    required String userId,
    required DocumentEntity document,
  });

  Future<Either<Failure, DocumentEntity>> updateDocument({
    required String userId,
    required DocumentEntity document,
  });

  Future<Either<Failure, void>> deleteDocument({
    required String userId,
    required String documentId,
    required String? cloudinaryPublicId,
    String? localPath,
  });

  Future<Either<Failure, DocumentEntity>> toggleBookmark({
    required String userId,
    required String documentId,
    required bool isBookmarked,
  });

  Future<Either<Failure, String>> updateAiSummary({
    required String userId,
    required String documentId,
    required String summary,
  });

  Future<Either<Failure, List<DocumentEntity>>> searchDocuments({
    required String userId,
    required String query,
  });
}

// ── Tag Repository ─────────────────────────────────────────────────────────────
abstract class TagRepository {
  Stream<List<TagEntity>> watchTags(String userId);

  Future<Either<Failure, List<TagEntity>>> getTags(String userId);

  Future<Either<Failure, TagEntity>> createTag({
    required String userId,
    required String name,
    required String colorHex,
  });

  Future<Either<Failure, void>> deleteTag({
    required String userId,
    required String tagId,
  });
}

// ── AI Repository ──────────────────────────────────────────────────────────────
abstract class AIRepository {
  Future<Either<Failure, String>> generateSummary({
    required String documentText,
    required String documentTitle,
  });

  Future<Either<Failure, String>> askQuestion({
    required String question,
    required String documentContext,
    required List<Map<String, String>> conversationHistory,
  });

  Future<Either<Failure, List<String>>> generateSuggestedQuestions({
    required String documentText,
    required String documentTitle,
  });

  Future<Either<Failure, String>> generateInsights({
    required List<DocumentEntity> documents,
  });
}

// ── Config Repository ──────────────────────────────────────────────────────────
abstract class ConfigRepository {
  Future<Either<Failure, AppConfigEntity>> getAppConfig();
}

// ── Chat Repository ────────────────────────────────────────────────────────────
abstract class ChatRepository {
  Future<Either<Failure, ChatSessionEntity>> getOrCreateChatSession({
    required String userId,
    required String documentId,
    required String documentTitle,
  });

  Future<Either<Failure, void>> saveChatMessage({
    required String userId,
    required String chatId,
    required ChatMessageEntity message,
  });

  Future<Either<Failure, List<ChatMessageEntity>>> getChatMessages({
    required String userId,
    required String chatId,
  });

  Future<Either<Failure, void>> clearChatHistory({
    required String userId,
    required String chatId,
  });
}
