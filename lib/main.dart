import 'package:brainvault/pages/splash/splash_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'core/di/injection_container.dart' as di;
import 'core/theme/app_theme.dart';
import 'presentation/blocs/auth/auth_bloc.dart';
import 'presentation/blocs/document/document_bloc.dart';
import 'presentation/blocs/ai_chat/ai_chat_bloc.dart';
import 'presentation/blocs/config/config_bloc.dart';
import 'presentation/blocs/tag/tag_bloc.dart';
import 'presentation/blocs/sync/sync_bloc.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0A0E1A),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Enable Firestore offline persistence for cross-device sync
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  await di.initDependencies();

  runApp(const BrainVaultApp());
}

class BrainVaultApp extends StatelessWidget {
  const BrainVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ConfigBloc>(
          create: (_) => di.sl<ConfigBloc>()..add(const LoadConfigEvent()),
        ),
        BlocProvider<AuthBloc>(
          create: (_) => di.sl<AuthBloc>()..add(const AppStarted()),
        ),
        BlocProvider<DocumentBloc>(
          create: (_) => di.sl<DocumentBloc>(),
        ),
        BlocProvider<AIChatBloc>(
          create: (_) => di.sl<AIChatBloc>(),
        ),
        BlocProvider<TagBloc>(
          create: (_) => di.sl<TagBloc>(),
        ),
        // ✅ SyncBloc provided globally so it survives tab changes
        BlocProvider<SyncBloc>(
          create: (_) => di.sl<SyncBloc>(),
        ),
      ],
      child: MaterialApp(
        title: 'BrainVault',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const SplashPage(),
      ),
    );
  }
}