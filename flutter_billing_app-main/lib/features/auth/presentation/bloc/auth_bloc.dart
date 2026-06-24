
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../config/routes/app_routes.dart';
import '../../data/models/user_model.dart';
import '../../domain/entities/user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  AuthBloc() : super(const AuthState()) {
    on<CheckAuthEvent>(_onCheckAuth);
    on<LoginEvent>(_onLogin);
    on<GoogleLoginEvent>(_onGoogleLogin);
    on<LogoutEvent>(_onLogout);
  }

  Future<void> _onCheckAuth(
      CheckAuthEvent event, Emitter<AuthState> emit) async {
    final box = await Hive.openBox<UserModel>('users');
    final user = box.get('current_user');
    if (user != null) {
      authNotifier.login();
      emit(AuthState(isLoggedIn: true, user: user));
    } else {
      authNotifier.logout();
      emit(const AuthState(isLoggedIn: false));
    }
  }

  Future<void> _onLogin(LoginEvent event, Emitter<AuthState> emit) async {
    final box = await Hive.openBox<UserModel>('users');
    final userModel = UserModel(
      name: event.name,
      phone: event.phone,
    );
    await box.put('current_user', userModel);
    authNotifier.login();
    emit(AuthState(isLoggedIn: true, user: userModel));
  }

  Future<void> _onGoogleLogin(
      GoogleLoginEvent event, Emitter<AuthState> emit) async {
    emit(state.copyWith(isLoading: true, error: null));
    try {
      final provider = GoogleAuthProvider();
      UserCredential result;

      try {
        result = await _firebaseAuth.signInWithPopup(provider);
      } catch (_) {
        await _firebaseAuth.signInWithRedirect(provider);
        result = await _firebaseAuth.getRedirectResult();
      }

      final fbUser = result.user;
      if (fbUser == null) {
        emit(state.copyWith(isLoading: false, error: 'Sign-in cancelled'));
        return;
      }

      final userModel = UserModel(
        name: fbUser.displayName ?? fbUser.email ?? 'Google User',
        phone: fbUser.phoneNumber ?? '',
        email: fbUser.email,
        photoUrl: fbUser.photoURL,
        authMethod: 'google',
      );

      final box = await Hive.openBox<UserModel>('users');
      await box.put('current_user', userModel);
      authNotifier.login();
      emit(AuthState(isLoggedIn: true, user: userModel));
    } on FirebaseAuthException catch (e) {
      emit(state.copyWith(
          isLoading: false,
          error: e.message ?? 'Google sign-in failed'));
    } catch (e) {
      emit(state.copyWith(
          isLoading: false,
          error: 'Google sign-in failed: $e'));
    }
  }

  Future<void> _onLogout(LogoutEvent event, Emitter<AuthState> emit) async {
    final box = await Hive.openBox<UserModel>('users');
    await box.delete('current_user');
    try {
      await _firebaseAuth.signOut();
    } catch (_) {}
    authNotifier.logout();
    emit(const AuthState(isLoggedIn: false));
  }
}
