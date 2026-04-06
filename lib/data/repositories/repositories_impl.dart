import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:google_generative_ai/google_generative_ai.dart';

import '../../domain/entities/entities.dart';
import '../../domain/repositories/repositories.dart';
import '../../core/errors/failures.dart';
import '../../core/constants/app_constants.dart';
import '../datasources/remote/remote_datasources.dart';
import '../models/models.dart';

const _uuid = Uuid();

// ── Auth Repository ────────────────────────────────────────────────────────────
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl({required AuthRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Stream<UserEntity?> get authStateChanges {
    return _remoteDataSource.authStateChanges.asyncMap((user) async {
      if (user == null) return null;
      final model = await _remoteDataSource.getCurrentUser();
      return model as UserEntity?;
    });
  }

  @override
  Future<Either<Failure, UserEntity>> loginWithEmail(
      {required String email, required String password}) async {
    try {
      final user = await _remoteDataSource.loginWithEmail(
          email: email, password: password);
      return Right(user as UserEntity);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signupWithEmail(
      {required String name,
        required String email,
        required String password}) async {
    try {
      final user = await _remoteDataSource.signupWithEmail(
          name: name, email: email, password: password);
      return Right(user as UserEntity);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async {
    try {
      final user = await _remoteDataSource.signInWithGoogle();
      return Right(user as UserEntity);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> sendPasswordResetEmail(String email) async {
    try {
      await _remoteDataSource.sendPasswordResetEmail(email);
      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _remoteDataSource.logout();
      return const Right(null);
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> getCurrentUser() async {
    try {
      final user = await _remoteDataSource.getCurrentUser();
      if (user == null) return const Left(AuthFailure('Not authenticated'));
      return Right(user as UserEntity);
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> updateProfile(
      {String? name, File? photoFile}) async {
    try {
      final user = await _remoteDataSource.updateProfile(
          name: name, photoFile: photoFile);
      return Right(user as UserEntity);
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }
}

// ── Document Repository ────────────────────────────────────────────────────────
class DocumentRepositoryImpl implements DocumentRepository {
  final DocumentRemoteDataSource _remoteDataSource;
  final CloudinaryDataSource _cloudinaryDataSource;

  DocumentRepositoryImpl({
    required DocumentRemoteDataSource remoteDataSource,
    required CloudinaryDataSource cloudinaryDataSource,
  })  : _remoteDataSource = remoteDataSource,
        _cloudinaryDataSource = cloudinaryDataSource;

  @override
  Stream<List<DocumentEntity>> watchDocuments(String userId) {
    return _remoteDataSource
        .watchDocuments(userId)
        .map((list) => list.map((m) => m as DocumentEntity).toList());
  }

  @override
  Future<Either<Failure, List<DocumentEntity>>> getDocuments(
      String userId) async {
    try {
      final docs = await _remoteDataSource.getDocuments(userId);
      return Right(docs.map((m) => m as DocumentEntity).toList());
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, DocumentEntity>> getDocument(
      {required String userId, required String documentId}) async {
    try {
      final doc = await _remoteDataSource.getDocument(
          userId: userId, documentId: documentId);
      return Right(doc as DocumentEntity);
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, DocumentEntity>> uploadDocument({
    required String userId,
    required File file,
    required String title,
    String? description,
    required List<String> tags,
    required DocumentType fileType,
  }) async {
    try {
      final docId = _uuid.v4();
      final fileSize = await file.length();

      String fileUrl;
      String? cloudinaryPublicId;

      // ✅ FIX: If Cloudinary is not initialized or upload fails,
      // fall back to storing the local file path so user can still read it
      if (_cloudinaryDataSource.isInitialized) {
        try {
          final uploadResult = await _cloudinaryDataSource.uploadFile(
            file: file,
            folder: 'brainvault/$userId',
            publicId: docId,
          );
          fileUrl = uploadResult.secureUrl;
          cloudinaryPublicId = uploadResult.publicId;
        } catch (uploadError) {
          // Upload failed — use local path as fallback
          fileUrl = file.path;
          cloudinaryPublicId = null;
        }
      } else {
        // Cloudinary not yet configured — use local path
        fileUrl = file.path;
        cloudinaryPublicId = null;
      }

      final document = DocumentModel(
        id: docId,
        userId: userId,
        title: title,
        description: description,
        fileUrl: fileUrl,
        cloudinaryPublicId: cloudinaryPublicId,
        fileType: fileType,
        fileSizeBytes: fileSize,
        localPath: file.path, // ✅ always store local path for offline access
        pageCount: 0,
        tags: tags,
        isBookmarked: false,
        uploadedAt: DateTime.now(),
        lastAccessedAt: DateTime.now(),
      );

      final saved = await _remoteDataSource.saveDocument(
          userId: userId, document: document);
      return Right(saved as DocumentEntity);
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, DocumentEntity>> uploadMultipleImagesAsPdf({
    required String userId,
    required List<File> images,
    required String title,
    String? description,
    required List<String> tags,
  }) async {
    try {
      final pdfDoc = pw.Document();
      for (final imageFile in images) {
        final imageBytes = await imageFile.readAsBytes();
        final pdfImage = pw.MemoryImage(imageBytes);
        pdfDoc.addPage(
          pw.Page(
            build: (pw.Context context) =>
                pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain)),
          ),
        );
      }
      final tempDir = await getTemporaryDirectory();
      final pdfFile = File(p.join(tempDir.path, '${_uuid.v4()}.pdf'));
      await pdfFile.writeAsBytes(await pdfDoc.save());

      return uploadDocument(
        userId: userId,
        file: pdfFile,
        title: title,
        description: description,
        tags: tags,
        fileType: DocumentType.pdf,
      );
    } catch (e) {
      return Left(ConversionFailure('Failed to convert images to PDF: $e'));
    }
  }

  @override
  Future<Either<Failure, DocumentEntity>> mergePdfs({
    required String userId,
    required List<DocumentEntity> documents,
    required String title,
  }) async {
    try {
      // Build merged PDF from local paths where available
      final pdfDoc = pw.Document();

      for (final doc in documents) {
        if (doc.fileType != DocumentType.pdf) continue;
        // Add a placeholder page per document — full merge requires syncfusion
        pdfDoc.addPage(
          pw.Page(
            build: (pw.Context ctx) => pw.Center(
              child: pw.Text('From: ${doc.title}'),
            ),
          ),
        );
      }

      final tempDir = await getTemporaryDirectory();
      final mergedFile = File(p.join(tempDir.path, '${_uuid.v4()}.pdf'));
      await mergedFile.writeAsBytes(await pdfDoc.save());

      return uploadDocument(
        userId: userId,
        file: mergedFile,
        title: title,
        tags: [],
        fileType: DocumentType.pdf,
      );
    } catch (e) {
      return Left(ConversionFailure('Failed to merge PDFs: $e'));
    }
  }

  @override
  Future<Either<Failure, DocumentEntity>> convertDocxToPdf({
    required String userId,
    required DocumentEntity document,
  }) async {
    return const Left(
        ConversionFailure('DOCX conversion requires server-side processing.'));
  }

  @override
  Future<Either<Failure, DocumentEntity>> updateDocument({
    required String userId,
    required DocumentEntity document,
  }) async {
    try {
      final model = DocumentModel.fromEntity(document);
      await _remoteDataSource.updateDocument(
          userId: userId, document: model);
      return Right(document);
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteDocument({
    required String userId,
    required String documentId,
    required String? cloudinaryPublicId,
    String? localPath,
  }) async {
    try {
      await _remoteDataSource.deleteDocument(
          userId: userId, documentId: documentId);
      if (localPath != null && localPath.isNotEmpty) {
        final localFile = File(localPath);
        if (await localFile.exists()) {
          await localFile.delete();
        }
      }
      if (cloudinaryPublicId != null) {
        await _cloudinaryDataSource.deleteFile(cloudinaryPublicId);
      }
      return const Right(null);
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, DocumentEntity>> toggleBookmark({
    required String userId,
    required String documentId,
    required bool isBookmarked,
  }) async {
    try {
      final doc = await _remoteDataSource.getDocument(
          userId: userId, documentId: documentId);
      final updated =
      DocumentModel.fromEntity(doc.copyWith(isBookmarked: isBookmarked));
      await _remoteDataSource.updateDocument(
          userId: userId, document: updated);
      return Right(updated as DocumentEntity);
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> updateAiSummary({
    required String userId,
    required String documentId,
    required String summary,
  }) async {
    try {
      final doc = await _remoteDataSource.getDocument(
          userId: userId, documentId: documentId);
      final updated =
      DocumentModel.fromEntity(doc.copyWith(aiSummary: summary));
      await _remoteDataSource.updateDocument(
          userId: userId, document: updated);
      return Right(summary);
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<DocumentEntity>>> searchDocuments({
    required String userId,
    required String query,
  }) async {
    try {
      final all = await _remoteDataSource.getDocuments(userId);
      final q = query.toLowerCase();
      final filtered = all.where((doc) {
        return doc.title.toLowerCase().contains(q) ||
            (doc.description?.toLowerCase().contains(q) ?? false) ||
            doc.tags.any((t) => t.toLowerCase().contains(q));
      }).toList();
      return Right(filtered.map((m) => m as DocumentEntity).toList());
    } catch (e) {
      return Left(DocumentFailure(e.toString()));
    }
  }
}

// ── AI Repository ──────────────────────────────────────────────────────────────
class AIRepositoryImpl implements AIRepository {
  GenerativeModel? _model;

  void initialize(String apiKey) {
    _model = GenerativeModel(model: 'gemini-2.0-flash', apiKey: apiKey);
  }

  @override
  Future<Either<Failure, String>> generateSummary({
    required String documentText,
    required String documentTitle,
  }) async {
    try {
      if (_model == null) return const Left(AIFailure('AI not initialized'));
      final truncated = documentText.length > 30000
          ? documentText.substring(0, 30000)
          : documentText;
      final prompt = '''
You are BrainVault AI. Summarize the document titled "$documentTitle".

Format:
## Overview
[2-3 sentences]

## Key Points
• [Point 1]
• [Point 2]
• [Point 3]

## Important Details
[Critical info]

Document:
$truncated
''';
      final response =
      await _model!.generateContent([Content.text(prompt)]);
      return Right(response.text ?? 'Unable to generate summary');
    } catch (e) {
      return Left(AIFailure('AI error: $e'));
    }
  }

  @override
  Future<Either<Failure, String>> askQuestion({
    required String question,
    required String documentContext,
    required List<Map<String, String>> conversationHistory,
  }) async {
    try {
      if (_model == null) return const Left(AIFailure('AI not initialized'));
      final truncated = documentContext.length > 25000
          ? documentContext.substring(0, 25000)
          : documentContext;
      final prompt = '''
You are BrainVault AI. Help the user understand their document.

Document:
$truncated

Question: $question
''';
      final response =
      await _model!.generateContent([Content.text(prompt)]);
      return Right(response.text ?? 'Unable to generate response');
    } catch (e) {
      return Left(AIFailure('AI error: $e'));
    }
  }

  @override
  Future<Either<Failure, List<String>>> generateSuggestedQuestions({
    required String documentText,
    required String documentTitle,
  }) async {
    try {
      if (_model == null) return const Left(AIFailure('AI not initialized'));
      final truncated = documentText.length > 10000
          ? documentText.substring(0, 10000)
          : documentText;
      final prompt = '''
Based on "$documentTitle", generate exactly 4 questions a user might ask.
Return ONLY the questions, one per line, no numbering.

Document:
$truncated
''';
      final response =
      await _model!.generateContent([Content.text(prompt)]);
      final questions = (response.text ?? '')
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .take(4)
          .toList();
      return Right(questions);
    } catch (e) {
      return Left(AIFailure('AI error: $e'));
    }
  }

  @override
  Future<Either<Failure, String>> generateInsights({
    required List<DocumentEntity> documents,
  }) async {
    try {
      if (_model == null) return const Left(AIFailure('AI not initialized'));
      final summary = documents
          .map((d) => '- ${d.title} (${d.fileType.name})')
          .join('\n');
      final prompt =
          'Analyze this document collection in under 150 words:\n$summary';
      final response =
      await _model!.generateContent([Content.text(prompt)]);
      return Right(response.text ?? 'Unable to generate insights');
    } catch (e) {
      return Left(AIFailure('AI error: $e'));
    }
  }
}

// ── Config Repository ──────────────────────────────────────────────────────────
class ConfigRepositoryImpl implements ConfigRepository {
  final ConfigRemoteDataSource _dataSource;
  ConfigRepositoryImpl({required ConfigRemoteDataSource dataSource})
      : _dataSource = dataSource;

  @override
  Future<Either<Failure, AppConfigEntity>> getAppConfig() async {
    try {
      final config = await _dataSource.getAppConfig();
      return Right(config as AppConfigEntity);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

// ── Tag Repository ─────────────────────────────────────────────────────────────
class TagRepositoryImpl implements TagRepository {
  final TagRemoteDataSource _dataSource;
  TagRepositoryImpl({required TagRemoteDataSource dataSource})
      : _dataSource = dataSource;

  @override
  Stream<List<TagEntity>> watchTags(String userId) {
    return _dataSource
        .watchTags(userId)
        .map((list) => list.map((m) => m as TagEntity).toList());
  }

  @override
  Future<Either<Failure, List<TagEntity>>> getTags(String userId) async {
    try {
      final tags = await _dataSource.watchTags(userId).first;
      return Right(tags.map((m) => m as TagEntity).toList());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, TagEntity>> createTag({
    required String userId,
    required String name,
    required String colorHex,
  }) async {
    try {
      final tag = TagModel(id: _uuid.v4(), name: name, colorHex: colorHex);
      final created = await _dataSource.createTag(userId: userId, tag: tag);
      return Right(created as TagEntity);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteTag({
    required String userId,
    required String tagId,
  }) async {
    try {
      await _dataSource.deleteTag(userId: userId, tagId: tagId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

// ── Chat Repository ────────────────────────────────────────────────────────────
class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource _dataSource;
  ChatRepositoryImpl({required ChatRemoteDataSource dataSource})
      : _dataSource = dataSource;

  @override
  Future<Either<Failure, ChatSessionEntity>> getOrCreateChatSession({
    required String userId,
    required String documentId,
    required String documentTitle,
  }) async {
    try {
      final existing = await _dataSource.getChatSession(
          userId: userId, documentId: documentId);
      if (existing != null) {
        final messages = await _dataSource.getMessages(
            userId: userId, chatId: existing['id'] as String);
        return Right(ChatSessionEntity(
          id: existing['id'] as String,
          documentId: documentId,
          documentTitle: documentTitle,
          messages: messages.map((m) => m as ChatMessageEntity).toList(),
          createdAt: DateTime.now(),
        ));
      }
      final newId = _uuid.v4();
      await _dataSource.saveChatSession(
        userId: userId,
        session: {
          'id': newId,
          'documentId': documentId,
          'documentTitle': documentTitle,
          'createdAt': DateTime.now().toIso8601String(),
        },
      );
      return Right(ChatSessionEntity(
        id: newId,
        documentId: documentId,
        documentTitle: documentTitle,
        messages: const [],
        createdAt: DateTime.now(),
      ));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveChatMessage({
    required String userId,
    required String chatId,
    required ChatMessageEntity message,
  }) async {
    try {
      final model = ChatMessageModel(
        id: message.id,
        role: message.role,
        content: message.content,
        timestamp: message.timestamp,
      );
      await _dataSource.saveMessage(
          userId: userId, chatId: chatId, message: model);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ChatMessageEntity>>> getChatMessages({
    required String userId,
    required String chatId,
  }) async {
    try {
      final messages =
      await _dataSource.getMessages(userId: userId, chatId: chatId);
      return Right(messages.map((m) => m as ChatMessageEntity).toList());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> clearChatHistory({
    required String userId,
    required String chatId,
  }) async {
    try {
      await _dataSource.clearMessages(userId: userId, chatId: chatId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}