import 'package:equatable/equatable.dart';

// ── Failures (Domain Layer) ──────────────────────────────────────────────────
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Authentication failed']);
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error occurred']);
}

class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Storage operation failed']);
}

class DocumentFailure extends Failure {
  const DocumentFailure([super.message = 'Document operation failed']);
}

class AIFailure extends Failure {
  const AIFailure([super.message = 'AI operation failed']);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Cache operation failed']);
}

class ValidationFailure extends Failure {
  const ValidationFailure([super.message = 'Validation failed']);
}

class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Permission denied']);
}

class ConversionFailure extends Failure {
  const ConversionFailure([super.message = 'File conversion failed']);
}

// ── Exceptions (Data Layer) ──────────────────────────────────────────────────
class NetworkException implements Exception {
  final String message;
  const NetworkException([this.message = 'No internet connection']);
}

class AuthException implements Exception {
  final String message;
  const AuthException([this.message = 'Authentication failed']);
}

class ServerException implements Exception {
  final String message;
  const ServerException([this.message = 'Server error occurred']);
}

class StorageException implements Exception {
  final String message;
  const StorageException([this.message = 'Storage operation failed']);
}

class DocumentException implements Exception {
  final String message;
  const DocumentException([this.message = 'Document operation failed']);
}

class AIException implements Exception {
  final String message;
  const AIException([this.message = 'AI operation failed']);
}

class CacheException implements Exception {
  final String message;
  const CacheException([this.message = 'Cache operation failed']);
}

class ConversionException implements Exception {
  final String message;
  const ConversionException([this.message = 'File conversion failed']);
}