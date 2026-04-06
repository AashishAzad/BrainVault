import 'dart:async';
import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/repositories/repositories.dart';
import '../../../domain/usecases/usecases.dart';

// ── Events ────────────────────────────────────────────────────────────────────
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AppStarted extends AuthEvent {
  const AppStarted();
}

class LoginWithEmailEvent extends AuthEvent {
  final String email;
  final String password;
  const LoginWithEmailEvent({required this.email, required this.password});
  @override
  List<Object?> get props => [email, password];
}

class SignupWithEmailEvent extends AuthEvent {
  final String name;
  final String email;
  final String password;
  const SignupWithEmailEvent({
    required this.name,
    required this.email,
    required this.password,
  });
  @override
  List<Object?> get props => [name, email, password];
}

class SignInWithGoogleEvent extends AuthEvent {
  const SignInWithGoogleEvent();
}

class LogoutEvent extends AuthEvent {
  const LogoutEvent();
}

class ForgotPasswordEvent extends AuthEvent {
  final String email;
  const ForgotPasswordEvent(this.email);
  @override
  List<Object?> get props => [email];
}

class UpdateProfileEvent extends AuthEvent {
  final String? name;
  final File? photoFile;
  const UpdateProfileEvent({this.name, this.photoFile});
  @override
  List<Object?> get props => [name];
}

class AuthStateChanged extends AuthEvent {
  final UserEntity? user;
  const AuthStateChanged(this.user);
  @override
  List<Object?> get props => [user];
}

// ── States ────────────────────────────────────────────────────────────────────
abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class Authenticated extends AuthState {
  final UserEntity user;
  const Authenticated(this.user);
  @override
  List<Object?> get props => [user];
}

class Unauthenticated extends AuthState {
  const Unauthenticated();
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
  @override
  List<Object?> get props => [message];
}

class PasswordResetSent extends AuthState {
  const PasswordResetSent();
}

class ProfileUpdated extends AuthState {
  final UserEntity user;
  const ProfileUpdated(this.user);
  @override
  List<Object?> get props => [user];
}

// ── BLoC ──────────────────────────────────────────────────────────────────────
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginWithEmailUseCase loginWithEmail;
  final SignupWithEmailUseCase signupWithEmail;
  final SignInWithGoogleUseCase signInWithGoogle;
  final LogoutUseCase logout;
  final ForgotPasswordUseCase forgotPassword;
  final UpdateProfileUseCase updateProfile;
  final AuthRepository authRepository;

  StreamSubscription<UserEntity?>? _authSubscription;

  AuthBloc({
    required this.loginWithEmail,
    required this.signupWithEmail,
    required this.signInWithGoogle,
    required this.logout,
    required this.forgotPassword,
    required this.updateProfile,
    required this.authRepository,
  }) : super(const AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoginWithEmailEvent>(_onLoginWithEmail);
    on<SignupWithEmailEvent>(_onSignupWithEmail);
    on<SignInWithGoogleEvent>(_onSignInWithGoogle);
    on<LogoutEvent>(_onLogout);
    on<ForgotPasswordEvent>(_onForgotPassword);
    on<UpdateProfileEvent>(_onUpdateProfile);
    on<AuthStateChanged>(_onAuthStateChanged);

    // Listen to auth state changes
    _authSubscription = authRepository.authStateChanges.listen((user) {
      add(AuthStateChanged(user));
    });
  }

  Future<void> _onAppStarted(AppStarted event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    // authStateChanges stream will handle the rest
  }

  void _onAuthStateChanged(AuthStateChanged event, Emitter<AuthState> emit) {
    if (event.user != null) {
      emit(Authenticated(event.user!));
    } else {
      emit(const Unauthenticated());
    }
  }

  Future<void> _onLoginWithEmail(
      LoginWithEmailEvent event,
      Emitter<AuthState> emit,
      ) async {
    emit(const AuthLoading());
    final result = await loginWithEmail(
      LoginParams(email: event.email, password: event.password),
    );
    result.fold(
          (failure) => emit(AuthError(failure.message)),
          (user) => emit(Authenticated(user)),
    );
  }

  Future<void> _onSignupWithEmail(
      SignupWithEmailEvent event,
      Emitter<AuthState> emit,
      ) async {
    emit(const AuthLoading());
    final result = await signupWithEmail(
      SignupParams(
        name: event.name,
        email: event.email,
        password: event.password,
      ),
    );
    result.fold(
          (failure) => emit(AuthError(failure.message)),
          (user) => emit(Authenticated(user)),
    );
  }

  Future<void> _onSignInWithGoogle(
      SignInWithGoogleEvent event,
      Emitter<AuthState> emit,
      ) async {
    emit(const AuthLoading());
    final result = await signInWithGoogle(const NoParams());
    result.fold(
          (failure) => emit(AuthError(failure.message)),
          (user) => emit(Authenticated(user)),
    );
  }

  Future<void> _onLogout(LogoutEvent event, Emitter<AuthState> emit) async {
    await logout(const NoParams());
    emit(const Unauthenticated());
  }

  Future<void> _onForgotPassword(
      ForgotPasswordEvent event,
      Emitter<AuthState> emit,
      ) async {
    emit(const AuthLoading());
    final result = await forgotPassword(event.email);
    result.fold(
          (failure) => emit(AuthError(failure.message)),
          (_) => emit(const PasswordResetSent()),
    );
  }

  Future<void> _onUpdateProfile(
      UpdateProfileEvent event,
      Emitter<AuthState> emit,
      ) async {
    emit(const AuthLoading());
    final result = await updateProfile(
      UpdateProfileParams(name: event.name, photoFile: event.photoFile),
    );
    result.fold(
          (failure) => emit(AuthError(failure.message)),
          (user) => emit(ProfileUpdated(user)),
    );
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    return super.close();
  }
}
