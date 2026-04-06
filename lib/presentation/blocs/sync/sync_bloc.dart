import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/datasources/remote/remote_datasources.dart';
import '../../../data/models/models.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/repositories/repositories.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// EVENTS
// ═══════════════════════════════════════════════════════════════════════════════

abstract class SyncEvent extends Equatable {
  const SyncEvent();
  @override
  List<Object?> get props => [];
}

/// Triggered on app start after user is authenticated + config is loaded
class StartSyncEvent extends SyncEvent {
  final String userId;
  const StartSyncEvent(this.userId);
  @override
  List<Object?> get props => [userId];
}

/// Triggered manually by user (pull to refresh)
class ForceResyncEvent extends SyncEvent {
  final String userId;
  const ForceResyncEvent(this.userId);
  @override
  List<Object?> get props => [userId];
}

// ═══════════════════════════════════════════════════════════════════════════════
// STATES
// ═══════════════════════════════════════════════════════════════════════════════

abstract class SyncState extends Equatable {
  const SyncState();
  @override
  List<Object?> get props => [];
}

class SyncIdle extends SyncState {
  const SyncIdle();
}

class SyncInProgress extends SyncState {
  /// Human-readable current action label shown in UI progress bar
  final String message;

  /// 0.0 → 1.0 overall progress
  final double progress;

  /// How many files have been processed
  final int done;

  /// Total files to process
  final int total;

  const SyncInProgress({
    required this.message,
    required this.progress,
    required this.done,
    required this.total,
  });

  @override
  List<Object?> get props => [message, progress, done, total];
}

class SyncCompleted extends SyncState {
  /// Number of docs uploaded to cloud during this sync
  final int uploadedCount;

  /// Number of docs pulled from cloud that weren't in the app
  final int pulledCount;

  const SyncCompleted({
    required this.uploadedCount,
    required this.pulledCount,
  });

  @override
  List<Object?> get props => [uploadedCount, pulledCount];
}

class SyncError extends SyncState {
  final String message;
  const SyncError(this.message);
  @override
  List<Object?> get props => [message];
}

// ═══════════════════════════════════════════════════════════════════════════════
// BLOC
// ═══════════════════════════════════════════════════════════════════════════════

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final DocumentRepository _documentRepository;
  final CloudinaryDataSource _cloudinaryDataSource;
  final DocumentRemoteDataSource _documentRemoteDataSource;

  SyncBloc({
    required DocumentRepository documentRepository,
    required CloudinaryDataSource cloudinaryDataSource,
    required DocumentRemoteDataSource documentRemoteDataSource,
  })  : _documentRepository = documentRepository,
        _cloudinaryDataSource = cloudinaryDataSource,
        _documentRemoteDataSource = documentRemoteDataSource,
        super(const SyncIdle()) {
    on<StartSyncEvent>(_onStartSync);
    on<ForceResyncEvent>(_onForceResync);
  }

  Future<void> _onStartSync(
      StartSyncEvent event, Emitter<SyncState> emit) async {
    await _runSync(event.userId, emit);
  }

  Future<void> _onForceResync(
      ForceResyncEvent event, Emitter<SyncState> emit) async {
    await _runSync(event.userId, emit);
  }

  // ── Core sync logic ────────────────────────────────────────────────────────
  Future<void> _runSync(String userId, Emitter<SyncState> emit) async {
    // Don't run if Cloudinary isn't ready
    if (!_cloudinaryDataSource.isInitialized) {
      emit(const SyncError('Cloudinary not configured yet'));
      return;
    }

    emit(const SyncInProgress(
      message: 'Checking documents...',
      progress: 0.0,
      done: 0,
      total: 0,
    ));

    try {
      // ── Step 1: Fetch all documents from Firestore ──────────────────────────
      final docsResult = await _documentRepository.getDocuments(userId);
      final allDocs = docsResult.fold((_) => <DocumentEntity>[], (d) => d);

      // ── Step 2: Find locally-stored docs that haven't been uploaded ─────────
      // A doc is "pending upload" when fileUrl is NOT an http URL (local path)
      final pendingUpload = allDocs
          .where((doc) =>
      doc.localPath != null &&
          doc.localPath!.isNotEmpty &&
          !(doc.fileUrl.startsWith('http://') ||
              doc.fileUrl.startsWith('https://')))
          .toList();

      final total = pendingUpload.length;
      int done = 0;
      int uploadedCount = 0;

      // ── Step 3: Upload each pending doc to Cloudinary ───────────────────────
      for (final doc in pendingUpload) {
        emit(SyncInProgress(
          message: 'Uploading "${doc.title}"...',
          progress: total > 0 ? done / total : 0,
          done: done,
          total: total,
        ));

        final localFile = File(doc.localPath!);
        if (!await localFile.exists()) {
          done++;
          continue; // File deleted locally — skip
        }

        try {
          final result = await _cloudinaryDataSource.uploadFile(
            file: localFile,
            folder: 'brainvault/$userId',
            publicId: doc.id,
          );

          // Update Firestore with the new cloud URL
          final updatedDoc = doc.copyWith(fileUrl: result.secureUrl);
          await _documentRepository.updateDocument(
            userId: userId,
            document: updatedDoc,
          );
          uploadedCount++;
        } catch (_) {
          // Upload failed for this doc — continue with others
        }

        done++;
      }

      // ── Step 4: Check for docs on Cloudinary not in the app ─────────────────
      // This would require Cloudinary Admin API (paid feature).
      // For the free tier: we rely on Firestore as the source of truth.
      // Firestore already has offline persistence so all docs are there.
      // No pull needed for free tier.
      const pulledCount = 0;

      emit(SyncCompleted(
        uploadedCount: uploadedCount,
        pulledCount: pulledCount,
      ));

      // Reset to idle after 4 seconds so the banner disappears
      await Future.delayed(const Duration(seconds: 4));
      if (!isClosed) emit(const SyncIdle());
    } catch (e) {
      emit(SyncError('Sync failed: $e'));
      await Future.delayed(const Duration(seconds: 3));
      if (!isClosed) emit(const SyncIdle());
    }
  }
}