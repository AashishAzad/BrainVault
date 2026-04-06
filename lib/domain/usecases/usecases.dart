import 'dart:io';
import 'package:dartz/dartz.dart';
import '../entities/entities.dart';
import '../repositories/repositories.dart';
import '../../core/errors/failures.dart';
import '../../core/constants/app_constants.dart';

// ── Base UseCase ───────────────────────────────────────────────────────────────
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

class NoParams {
  const NoParams();
}

// ═══════════════════════════════════════════════════════════════════════════════
// AUTH USE CASES
// ═══════════════════════════════════════════════════════════════════════════════

class LoginWithEmailUseCase extends UseCase<UserEntity, LoginParams> {
  final AuthRepository repository;
  LoginWithEmailUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(LoginParams params) {
    return repository.loginWithEmail(
      email: params.email,
      password: params.password,
    );
  }
}

class LoginParams {
  final String email;
  final String password;
  const LoginParams({required this.email, required this.password});
}

// ─────────────────────────────────────────────────────────────────────────────

class SignupWithEmailUseCase extends UseCase<UserEntity, SignupParams> {
  final AuthRepository repository;
  SignupWithEmailUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(SignupParams params) {
    return repository.signupWithEmail(
      name: params.name,
      email: params.email,
      password: params.password,
    );
  }
}

class SignupParams {
  final String name;
  final String email;
  final String password;
  const SignupParams({
    required this.name,
    required this.email,
    required this.password,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class SignInWithGoogleUseCase extends UseCase<UserEntity, NoParams> {
  final AuthRepository repository;
  SignInWithGoogleUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(NoParams params) {
    return repository.signInWithGoogle();
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class LogoutUseCase extends UseCase<void, NoParams> {
  final AuthRepository repository;
  LogoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) {
    return repository.logout();
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class ForgotPasswordUseCase extends UseCase<void, String> {
  final AuthRepository repository;
  ForgotPasswordUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String email) {
    return repository.sendPasswordResetEmail(email);
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class UpdateProfileUseCase extends UseCase<UserEntity, UpdateProfileParams> {
  final AuthRepository repository;
  UpdateProfileUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(UpdateProfileParams params) {
    return repository.updateProfile(
      name: params.name,
      photoFile: params.photoFile,
    );
  }
}

class UpdateProfileParams {
  final String? name;
  final File? photoFile;
  const UpdateProfileParams({this.name, this.photoFile});
}

// ═══════════════════════════════════════════════════════════════════════════════
// DOCUMENT USE CASES
// ═══════════════════════════════════════════════════════════════════════════════

class WatchDocumentsUseCase {
  final DocumentRepository repository;
  WatchDocumentsUseCase(this.repository);

  Stream<List<DocumentEntity>> call(String userId) {
    return repository.watchDocuments(userId);
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class UploadDocumentUseCase extends UseCase<DocumentEntity, UploadDocumentParams> {
  final DocumentRepository repository;
  UploadDocumentUseCase(this.repository);

  @override
  Future<Either<Failure, DocumentEntity>> call(UploadDocumentParams params) {
    return repository.uploadDocument(
      userId: params.userId,
      file: params.file,
      title: params.title,
      description: params.description,
      tags: params.tags,
      fileType: params.fileType,
    );
  }
}

class UploadDocumentParams {
  final String userId;
  final File file;
  final String title;
  final String? description;
  final List<String> tags;
  final DocumentType fileType;

  const UploadDocumentParams({
    required this.userId,
    required this.file,
    required this.title,
    this.description,
    required this.tags,
    required this.fileType,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class MergePdfsUseCase extends UseCase<DocumentEntity, MergePdfsParams> {
  final DocumentRepository repository;
  MergePdfsUseCase(this.repository);

  @override
  Future<Either<Failure, DocumentEntity>> call(MergePdfsParams params) {
    return repository.mergePdfs(
      userId: params.userId,
      documents: params.documents,
      title: params.title,
    );
  }
}

class MergePdfsParams {
  final String userId;
  final List<DocumentEntity> documents;
  final String title;
  const MergePdfsParams({
    required this.userId,
    required this.documents,
    required this.title,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class ConvertImagesToPdfUseCase
    extends UseCase<DocumentEntity, ConvertImagesParams> {
  final DocumentRepository repository;
  ConvertImagesToPdfUseCase(this.repository);

  @override
  Future<Either<Failure, DocumentEntity>> call(ConvertImagesParams params) {
    return repository.uploadMultipleImagesAsPdf(
      userId: params.userId,
      images: params.images,
      title: params.title,
      description: params.description,
      tags: params.tags,
    );
  }
}

class ConvertImagesParams {
  final String userId;
  final List<File> images;
  final String title;
  final String? description;
  final List<String> tags;
  const ConvertImagesParams({
    required this.userId,
    required this.images,
    required this.title,
    this.description,
    required this.tags,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class DeleteDocumentUseCase extends UseCase<void, DeleteDocumentParams> {
  final DocumentRepository repository;
  DeleteDocumentUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(DeleteDocumentParams params) {
    return repository.deleteDocument(
      userId: params.userId,
      documentId: params.documentId,
      cloudinaryPublicId: params.cloudinaryPublicId,
      localPath: params.localPath,
    );
  }
}

class DeleteDocumentParams {
  final String userId;
  final String documentId;
  final String? cloudinaryPublicId;
  final String? localPath;
  const DeleteDocumentParams({
    required this.userId,
    required this.documentId,
    this.cloudinaryPublicId,
    this.localPath,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class ToggleBookmarkUseCase
    extends UseCase<DocumentEntity, ToggleBookmarkParams> {
  final DocumentRepository repository;
  ToggleBookmarkUseCase(this.repository);

  @override
  Future<Either<Failure, DocumentEntity>> call(ToggleBookmarkParams params) {
    return repository.toggleBookmark(
      userId: params.userId,
      documentId: params.documentId,
      isBookmarked: params.isBookmarked,
    );
  }
}

class ToggleBookmarkParams {
  final String userId;
  final String documentId;
  final bool isBookmarked;
  const ToggleBookmarkParams({
    required this.userId,
    required this.documentId,
    required this.isBookmarked,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class SearchDocumentsUseCase
    extends UseCase<List<DocumentEntity>, SearchParams> {
  final DocumentRepository repository;
  SearchDocumentsUseCase(this.repository);

  @override
  Future<Either<Failure, List<DocumentEntity>>> call(SearchParams params) {
    return repository.searchDocuments(
      userId: params.userId,
      query: params.query,
    );
  }
}

class SearchParams {
  final String userId;
  final String query;
  const SearchParams({required this.userId, required this.query});
}

// ═══════════════════════════════════════════════════════════════════════════════
// AI USE CASES
// ═══════════════════════════════════════════════════════════════════════════════

class GenerateSummaryUseCase extends UseCase<String, SummaryParams> {
  final AIRepository repository;
  GenerateSummaryUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(SummaryParams params) {
    return repository.generateSummary(
      documentText: params.documentText,
      documentTitle: params.documentTitle,
    );
  }
}

class SummaryParams {
  final String documentText;
  final String documentTitle;
  const SummaryParams({
    required this.documentText,
    required this.documentTitle,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class AskAIUseCase extends UseCase<String, AskAIParams> {
  final AIRepository repository;
  AskAIUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(AskAIParams params) {
    return repository.askQuestion(
      question: params.question,
      documentContext: params.documentContext,
      conversationHistory: params.conversationHistory,
    );
  }
}

class AskAIParams {
  final String question;
  final String documentContext;
  final List<Map<String, String>> conversationHistory;
  const AskAIParams({
    required this.question,
    required this.documentContext,
    required this.conversationHistory,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class GenerateSuggestedQuestionsUseCase
    extends UseCase<List<String>, SummaryParams> {
  final AIRepository repository;
  GenerateSuggestedQuestionsUseCase(this.repository);

  @override
  Future<Either<Failure, List<String>>> call(SummaryParams params) {
    return repository.generateSuggestedQuestions(
      documentText: params.documentText,
      documentTitle: params.documentTitle,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class GetAppConfigUseCase extends UseCase<AppConfigEntity, NoParams> {
  final ConfigRepository repository;
  GetAppConfigUseCase(this.repository);

  @override
  Future<Either<Failure, AppConfigEntity>> call(NoParams params) {
    return repository.getAppConfig();
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class WatchTagsUseCase {
  final TagRepository repository;
  WatchTagsUseCase(this.repository);

  Stream<List<TagEntity>> call(String userId) {
    return repository.watchTags(userId);
  }
}

class CreateTagUseCase extends UseCase<TagEntity, CreateTagParams> {
  final TagRepository repository;
  CreateTagUseCase(this.repository);

  @override
  Future<Either<Failure, TagEntity>> call(CreateTagParams params) {
    return repository.createTag(
      userId: params.userId,
      name: params.name,
      colorHex: params.colorHex,
    );
  }
}

class CreateTagParams {
  final String userId;
  final String name;
  final String colorHex;
  const CreateTagParams({
    required this.userId,
    required this.name,
    required this.colorHex,
  });
}
