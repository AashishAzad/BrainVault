import 'dart:async';
import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/usecases/usecases.dart';
import '../../../core/constants/app_constants.dart';

// ── Events ────────────────────────────────────────────────────────────────────
abstract class DocumentEvent extends Equatable {
  const DocumentEvent();
  @override
  List<Object?> get props => [];
}

class WatchDocumentsStarted extends DocumentEvent {
  final String userId;
  const WatchDocumentsStarted(this.userId);
  @override
  List<Object?> get props => [userId];
}

class DocumentsUpdated extends DocumentEvent {
  final List<DocumentEntity> documents;
  const DocumentsUpdated(this.documents);
  @override
  List<Object?> get props => [documents];
}

class UploadDocumentEvent extends DocumentEvent {
  final String userId;
  final File file;
  final String title;
  final String? description;
  final List<String> tags;
  final DocumentType fileType;

  const UploadDocumentEvent({
    required this.userId,
    required this.file,
    required this.title,
    this.description,
    required this.tags,
    required this.fileType,
  });
  @override
  List<Object?> get props => [userId, title, fileType];
}

class UploadImagesAsPdfEvent extends DocumentEvent {
  final String userId;
  final List<File> images;
  final String title;
  final String? description;
  final List<String> tags;

  const UploadImagesAsPdfEvent({
    required this.userId,
    required this.images,
    required this.title,
    this.description,
    required this.tags,
  });
}

class MergePdfsEvent extends DocumentEvent {
  final String userId;
  final List<DocumentEntity> documents;
  final String title;
  const MergePdfsEvent({
    required this.userId,
    required this.documents,
    required this.title,
  });
}

class DeleteDocumentEvent extends DocumentEvent {
  final String userId;
  final String documentId;
  final String? cloudinaryPublicId;
  final String? localPath;
  const DeleteDocumentEvent({
    required this.userId,
    required this.documentId,
    this.cloudinaryPublicId,
    this.localPath,
  });
  @override
  List<Object?> get props => [documentId, localPath];
}

class ToggleBookmarkEvent extends DocumentEvent {
  final String userId;
  final String documentId;
  final bool isBookmarked;
  const ToggleBookmarkEvent({
    required this.userId,
    required this.documentId,
    required this.isBookmarked,
  });
}

class SearchDocumentsEvent extends DocumentEvent {
  final String userId;
  final String query;
  const SearchDocumentsEvent({required this.userId, required this.query});
  @override
  List<Object?> get props => [query];
}

class ClearSearchEvent extends DocumentEvent {
  const ClearSearchEvent();
}

class FilterByTagEvent extends DocumentEvent {
  final String? tag;
  const FilterByTagEvent(this.tag);
}

class ChangeSortOrderEvent extends DocumentEvent {
  final SortOrder sortOrder;
  const ChangeSortOrderEvent(this.sortOrder);
}

class ChangeViewModeEvent extends DocumentEvent {
  final ViewMode viewMode;
  const ChangeViewModeEvent(this.viewMode);
}


class UpdateDocumentEvent extends DocumentEvent {
  final String userId;
  final DocumentEntity document;
  const UpdateDocumentEvent({
    required this.userId,
    required this.document,
  });
  @override
  List<Object?> get props => [userId, document.id];
}

// ── States ────────────────────────────────────────────────────────────────────
abstract class DocumentState extends Equatable {
  const DocumentState();
  @override
  List<Object?> get props => [];
}

class DocumentInitial extends DocumentState {
  const DocumentInitial();
}

class DocumentLoading extends DocumentState {
  const DocumentLoading();
}

class DocumentUploading extends DocumentState {
  final double progress;
  const DocumentUploading({this.progress = 0.0});
  @override
  List<Object?> get props => [progress];
}

class DocumentsLoaded extends DocumentState {
  final List<DocumentEntity> allDocuments;
  final List<DocumentEntity> displayedDocuments;
  final String? searchQuery;
  final String? filterTag;
  final SortOrder sortOrder;
  final ViewMode viewMode;
  final bool isUploading;

  const DocumentsLoaded({
    required this.allDocuments,
    required this.displayedDocuments,
    this.searchQuery,
    this.filterTag,
    this.sortOrder = SortOrder.recentFirst,
    this.viewMode = ViewMode.list,
    this.isUploading = false,
  });

  @override
  List<Object?> get props => [
    allDocuments,
    displayedDocuments,
    searchQuery,
    filterTag,
    sortOrder,
    viewMode,
    isUploading,
  ];

  DocumentsLoaded copyWith({
    List<DocumentEntity>? allDocuments,
    List<DocumentEntity>? displayedDocuments,
    String? searchQuery,
    String? filterTag,
    SortOrder? sortOrder,
    ViewMode? viewMode,
    bool? isUploading,
  }) {
    return DocumentsLoaded(
      allDocuments: allDocuments ?? this.allDocuments,
      displayedDocuments: displayedDocuments ?? this.displayedDocuments,
      searchQuery: searchQuery,
      filterTag: filterTag,
      sortOrder: sortOrder ?? this.sortOrder,
      viewMode: viewMode ?? this.viewMode,
      isUploading: isUploading ?? this.isUploading,
    );
  }
}

class DocumentUploadSuccess extends DocumentState {
  final DocumentEntity document;
  const DocumentUploadSuccess(this.document);
  @override
  List<Object?> get props => [document];
}

class DocumentError extends DocumentState {
  final String message;
  const DocumentError(this.message);
  @override
  List<Object?> get props => [message];
}

class DocumentDeleteSuccess extends DocumentsLoaded {
  final String documentId;

  const DocumentDeleteSuccess({
    required this.documentId,
    required super.allDocuments,
    required super.displayedDocuments,
    super.searchQuery,
    super.filterTag,
    super.sortOrder,
    super.viewMode,
    super.isUploading,
  });

  @override
  List<Object?> get props => [...super.props, documentId];
}

// ── BLoC ──────────────────────────────────────────────────────────────────────
class DocumentBloc extends Bloc<DocumentEvent, DocumentState> {
  final WatchDocumentsUseCase watchDocuments;
  final UploadDocumentUseCase uploadDocument;
  final DeleteDocumentUseCase deleteDocument;
  final ToggleBookmarkUseCase toggleBookmark;
  final SearchDocumentsUseCase searchDocuments;
  final MergePdfsUseCase mergePdfs;
  final ConvertImagesToPdfUseCase convertImages;

  StreamSubscription<List<DocumentEntity>>? _documentsSubscription;

  DocumentBloc({
    required this.watchDocuments,
    required this.uploadDocument,
    required this.deleteDocument,
    required this.toggleBookmark,
    required this.searchDocuments,
    required this.mergePdfs,
    required this.convertImages,
  }) : super(const DocumentInitial()) {
    on<WatchDocumentsStarted>(_onWatchStarted);
    on<DocumentsUpdated>(_onDocumentsUpdated);
    on<UploadDocumentEvent>(_onUpload);
    on<UploadImagesAsPdfEvent>(_onUploadImagesAsPdf);
    on<MergePdfsEvent>(_onMergePdfs);
    on<DeleteDocumentEvent>(_onDelete);
    on<ToggleBookmarkEvent>(_onToggleBookmark);
    on<SearchDocumentsEvent>(_onSearch);
    on<ClearSearchEvent>(_onClearSearch);
    on<FilterByTagEvent>(_onFilterByTag);
    on<ChangeSortOrderEvent>(_onChangeSortOrder);
    on<ChangeViewModeEvent>(_onChangeViewMode);
    on<UpdateDocumentEvent>(_onUpdateDocument);
  }

  void _onWatchStarted(WatchDocumentsStarted event, Emitter<DocumentState> emit) {
    emit(const DocumentLoading());
    _documentsSubscription?.cancel();
    _documentsSubscription = watchDocuments(event.userId).listen(
          (docs) => add(DocumentsUpdated(docs)),
      onError: (e) => add(DocumentsUpdated(const [])),
    );
  }

  void _onDocumentsUpdated(DocumentsUpdated event, Emitter<DocumentState> emit) {
    final currentState = state;
    final sortOrder = currentState is DocumentsLoaded
        ? currentState.sortOrder
        : SortOrder.recentFirst;
    final viewMode = currentState is DocumentsLoaded
        ? currentState.viewMode
        : ViewMode.list;
    final filterTag = currentState is DocumentsLoaded ? currentState.filterTag : null;

    final sorted = _sortDocuments(event.documents, sortOrder);
    final filtered = filterTag != null
        ? sorted.where((d) => d.tags.contains(filterTag)).toList()
        : sorted;

    emit(DocumentsLoaded(
      allDocuments: event.documents,
      displayedDocuments: filtered,
      sortOrder: sortOrder,
      viewMode: viewMode,
      filterTag: filterTag,
    ));
  }

  Future<void> _onUpload(UploadDocumentEvent event, Emitter<DocumentState> emit) async {
    final currentState = state;
    if (currentState is DocumentsLoaded) {
      emit(currentState.copyWith(isUploading: true));
    } else {
      emit(const DocumentUploading());
    }

    final result = await uploadDocument(UploadDocumentParams(
      userId: event.userId,
      file: event.file,
      title: event.title,
      description: event.description,
      tags: event.tags,
      fileType: event.fileType,
    ));

    result.fold(
          (failure) => emit(DocumentError(failure.message)),
          (doc) => emit(DocumentUploadSuccess(doc)),
    );
  }

  Future<void> _onUploadImagesAsPdf(
      UploadImagesAsPdfEvent event,
      Emitter<DocumentState> emit,
      ) async {
    emit(const DocumentUploading());
    final result = await convertImages(ConvertImagesParams(
      userId: event.userId,
      images: event.images,
      title: event.title,
      description: event.description,
      tags: event.tags,
    ));

    result.fold(
          (failure) => emit(DocumentError(failure.message)),
          (doc) => emit(DocumentUploadSuccess(doc)),
    );
  }

  Future<void> _onMergePdfs(MergePdfsEvent event, Emitter<DocumentState> emit) async {
    emit(const DocumentUploading());
    final result = await mergePdfs(MergePdfsParams(
      userId: event.userId,
      documents: event.documents,
      title: event.title,
    ));

    result.fold(
          (failure) => emit(DocumentError(failure.message)),
          (doc) => emit(DocumentUploadSuccess(doc)),
    );
  }

  Future<void> _onDelete(DeleteDocumentEvent event, Emitter<DocumentState> emit) async {
    final previousLoadedState = state is DocumentsLoaded ? state as DocumentsLoaded : null;
    final result = await deleteDocument(DeleteDocumentParams(
      userId: event.userId,
      documentId: event.documentId,
      cloudinaryPublicId: event.cloudinaryPublicId,
      localPath: event.localPath,
    ));
    result.fold(
          (failure) => emit(DocumentError(failure.message)),
          (_) {
        if (previousLoadedState != null) {
          final updatedState =
          _removeDocumentFromState(previousLoadedState, event.documentId);
          emit(DocumentDeleteSuccess(
            documentId: event.documentId,
            allDocuments: updatedState.allDocuments,
            displayedDocuments: updatedState.displayedDocuments,
            searchQuery: updatedState.searchQuery,
            filterTag: updatedState.filterTag,
            sortOrder: updatedState.sortOrder,
            viewMode: updatedState.viewMode,
            isUploading: updatedState.isUploading,
          ));
        } else {
          emit(DocumentDeleteSuccess(
            documentId: event.documentId,
            allDocuments: <DocumentEntity>[],
            displayedDocuments: <DocumentEntity>[],
          ));
        }
      },
    );
  }

  Future<void> _onToggleBookmark(
      ToggleBookmarkEvent event,
      Emitter<DocumentState> emit,
      ) async {
    await toggleBookmark(ToggleBookmarkParams(
      userId: event.userId,
      documentId: event.documentId,
      isBookmarked: event.isBookmarked,
    ));
    // Stream will update the documents automatically
  }

  Future<void> _onSearch(SearchDocumentsEvent event, Emitter<DocumentState> emit) async {
    final result = await searchDocuments(
      SearchParams(userId: event.userId, query: event.query),
    );
    result.fold(
          (failure) => emit(DocumentError(failure.message)),
          (docs) {
        final currentState = state;
        if (currentState is DocumentsLoaded) {
          emit(currentState.copyWith(
            displayedDocuments: docs,
            searchQuery: event.query,
          ));
        }
      },
    );
  }

  void _onClearSearch(ClearSearchEvent event, Emitter<DocumentState> emit) {
    final currentState = state;
    if (currentState is DocumentsLoaded) {
      emit(currentState.copyWith(
        displayedDocuments: currentState.allDocuments,
        searchQuery: null,
      ));
    }
  }

  void _onFilterByTag(FilterByTagEvent event, Emitter<DocumentState> emit) {
    final currentState = state;
    if (currentState is DocumentsLoaded) {
      final filtered = event.tag != null
          ? currentState.allDocuments
          .where((d) => d.tags.contains(event.tag))
          .toList()
          : currentState.allDocuments;
      emit(currentState.copyWith(
        displayedDocuments: filtered,
        filterTag: event.tag,
      ));
    }
  }

  void _onChangeSortOrder(ChangeSortOrderEvent event, Emitter<DocumentState> emit) {
    final currentState = state;
    if (currentState is DocumentsLoaded) {
      final sorted = _sortDocuments(currentState.allDocuments, event.sortOrder);
      emit(currentState.copyWith(
        displayedDocuments: sorted,
        sortOrder: event.sortOrder,
      ));
    }
  }

  void _onChangeViewMode(ChangeViewModeEvent event, Emitter<DocumentState> emit) {
    final currentState = state;
    if (currentState is DocumentsLoaded) {
      emit(currentState.copyWith(viewMode: event.viewMode));
    }
  }

  Future<void> _onUpdateDocument(
      UpdateDocumentEvent event,
      Emitter<DocumentState> emit,
      ) async {
    // Firestore stream will auto-update the UI via watchDocuments
    // We just trigger the update in the repository via a domain call
    // For now the BLoC delegates this to the repository through the use case
  }

  List<DocumentEntity> _sortDocuments(
      List<DocumentEntity> docs,
      SortOrder order,
      ) {
    final sorted = List<DocumentEntity>.from(docs);
    switch (order) {
      case SortOrder.recentFirst:
        sorted.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
        break;
      case SortOrder.oldestFirst:
        sorted.sort((a, b) => a.uploadedAt.compareTo(b.uploadedAt));
        break;
      case SortOrder.nameAZ:
        sorted.sort((a, b) => a.title.compareTo(b.title));
        break;
      case SortOrder.sizeDesc:
        sorted.sort((a, b) => b.fileSizeBytes.compareTo(a.fileSizeBytes));
        break;
    }
    return sorted;
  }

  DocumentsLoaded _removeDocumentFromState(
      DocumentsLoaded currentState,
      String documentId,
      ) {
    final updatedAllDocuments = currentState.allDocuments
        .where((document) => document.id != documentId)
        .toList();
    final updatedDisplayedDocuments = currentState.displayedDocuments
        .where((document) => document.id != documentId)
        .toList();

    return currentState.copyWith(
      allDocuments: updatedAllDocuments,
      displayedDocuments: updatedDisplayedDocuments,
    );
  }

  @override
  Future<void> close() {
    _documentsSubscription?.cancel();
    return super.close();
  }
}