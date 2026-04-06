import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/datasources/remote/remote_datasources.dart';
import '../../data/repositories/repositories_impl.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/usecases/usecases.dart';
import '../../presentation/blocs/auth/auth_bloc.dart';
import '../../presentation/blocs/document/document_bloc.dart';
import '../../presentation/blocs/ai_chat/ai_chat_bloc.dart';
import '../../presentation/blocs/tag/tag_bloc.dart';
import '../../presentation/blocs/config/config_bloc.dart';
import '../../presentation/blocs/sync/sync_bloc.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // ── Firebase ──────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => FirebaseAuth.instance);
  sl.registerLazySingleton(() => FirebaseFirestore.instance);
  sl.registerLazySingleton(() => GoogleSignIn.instance);

  // ── DataSources ───────────────────────────────────────────────────────────
  sl.registerLazySingleton<AuthRemoteDataSource>(
        () => AuthRemoteDataSourceImpl(
      auth: sl(),
      firestore: sl(),
      googleSignIn: sl(),
    ),
  );

  sl.registerLazySingleton<DocumentRemoteDataSource>(
        () => DocumentRemoteDataSourceImpl(firestore: sl()),
  );

  sl.registerLazySingleton<CloudinaryDataSourceImpl>(
        () => CloudinaryDataSourceImpl(),
  );

  sl.registerLazySingleton<CloudinaryDataSource>(
        () => sl<CloudinaryDataSourceImpl>(),
  );

  sl.registerLazySingleton<ConfigRemoteDataSource>(
        () => ConfigRemoteDataSourceImpl(firestore: sl()),
  );

  sl.registerLazySingleton<TagRemoteDataSource>(
        () => TagRemoteDataSourceImpl(firestore: sl()),
  );

  sl.registerLazySingleton<ChatRemoteDataSource>(
        () => ChatRemoteDataSourceImpl(firestore: sl()),
  );

  // ── Repositories ──────────────────────────────────────────────────────────
  sl.registerLazySingleton<AuthRepository>(
        () => AuthRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<DocumentRepository>(
        () => DocumentRepositoryImpl(
      remoteDataSource: sl(),
      cloudinaryDataSource: sl(),
    ),
  );

  sl.registerLazySingleton<AIRepositoryImpl>(() => AIRepositoryImpl());
  sl.registerLazySingleton<AIRepository>(() => sl<AIRepositoryImpl>());

  sl.registerLazySingleton<ConfigRepository>(
        () => ConfigRepositoryImpl(dataSource: sl()),
  );

  sl.registerLazySingleton<TagRepository>(
        () => TagRepositoryImpl(dataSource: sl()),
  );

  sl.registerLazySingleton<ChatRepository>(
        () => ChatRepositoryImpl(dataSource: sl()),
  );

  // ── Use Cases ─────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => LoginWithEmailUseCase(sl()));
  sl.registerLazySingleton(() => SignupWithEmailUseCase(sl()));
  sl.registerLazySingleton(() => SignInWithGoogleUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => ForgotPasswordUseCase(sl()));
  sl.registerLazySingleton(() => UpdateProfileUseCase(sl()));
  sl.registerLazySingleton(() => WatchDocumentsUseCase(sl()));
  sl.registerLazySingleton(() => UploadDocumentUseCase(sl()));
  sl.registerLazySingleton(() => MergePdfsUseCase(sl()));
  sl.registerLazySingleton(() => ConvertImagesToPdfUseCase(sl()));
  sl.registerLazySingleton(() => DeleteDocumentUseCase(sl()));
  sl.registerLazySingleton(() => ToggleBookmarkUseCase(sl()));
  sl.registerLazySingleton(() => SearchDocumentsUseCase(sl()));
  sl.registerLazySingleton(() => GenerateSummaryUseCase(sl()));
  sl.registerLazySingleton(() => AskAIUseCase(sl()));
  sl.registerLazySingleton(() => GenerateSuggestedQuestionsUseCase(sl()));
  sl.registerLazySingleton(() => GetAppConfigUseCase(sl()));
  sl.registerLazySingleton(() => WatchTagsUseCase(sl()));
  sl.registerLazySingleton(() => CreateTagUseCase(sl()));

  // ── BLoCs ─────────────────────────────────────────────────────────────────
  sl.registerFactory(
        () => AuthBloc(
      loginWithEmail: sl(),
      signupWithEmail: sl(),
      signInWithGoogle: sl(),
      logout: sl(),
      forgotPassword: sl(),
      updateProfile: sl(),
      authRepository: sl(),
    ),
  );

  sl.registerFactory(
        () => DocumentBloc(
      watchDocuments: sl(),
      uploadDocument: sl(),
      deleteDocument: sl(),
      toggleBookmark: sl(),
      searchDocuments: sl(),
      mergePdfs: sl(),
      convertImages: sl(),
    ),
  );

  sl.registerFactory(
        () => AIChatBloc(
      askAI: sl(),
      generateSummary: sl(),
      generateSuggestedQuestions: sl(),
      chatRepository: sl(),
    ),
  );

  sl.registerFactory(
        () => TagBloc(
      watchTags: sl(),
      createTag: sl(),
    ),
  );

  sl.registerFactory(
        () => ConfigBloc(
      getAppConfig: sl(),
      aiRepository: sl(),
      cloudinaryDataSource: sl(),
    ),
  );

  // ✅ SyncBloc — registered as factory so each session gets fresh state
  sl.registerFactory(
        () => SyncBloc(
      documentRepository: sl(),
      cloudinaryDataSource: sl(),
      documentRemoteDataSource: sl(),
    ),
  );
}