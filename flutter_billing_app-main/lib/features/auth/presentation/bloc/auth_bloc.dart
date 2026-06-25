
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../config/routes/app_routes.dart';
import '../../../shop/data/models/shop_model.dart';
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
      _checkNeedsSetup();
      emit(AuthState(isLoggedIn: true, user: user));
    } else {
      authNotifier.logout();
      emit(const AuthState(isLoggedIn: false));
    }
  }

  Future<void> _onLogin(LoginEvent event, Emitter<AuthState> emit) async {
    emit(state.copyWith(isLoading: true, error: null));
    final box = await Hive.openBox<UserModel>('users');

    // Check if user already exists
    final existingUser = box.get(event.email);
    if (existingUser != null) {
      // Verify password
      if (existingUser.password != event.password) {
        emit(state.copyWith(
          isLoading: false,
          error: 'Invalid password',
        ));
        return;
      }
    }

    final userModel = UserModel(
      name: event.name,
      email: event.email,
      password: event.password,
    );
    await box.put('current_user', userModel);
    // Save by email key for future login verification
    if (existingUser == null) {
      await box.put(event.email, userModel);
    }
    authNotifier.login();
    _checkNeedsSetup();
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
        email: fbUser.email ?? '${fbUser.uid}@google.com',
        password: '',
        phone: fbUser.phoneNumber ?? '',
        photoUrl: fbUser.photoURL,
        authMethod: 'google',
      );

      final box = await Hive.openBox<UserModel>('users');
      await box.put('current_user', userModel);
      authNotifier.login();
      _checkNeedsSetup();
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

  void _checkNeedsSetup() {
    try {
      final shopBox = Hive.box<ShopModel>('shop');
      final shop = shopBox.get('shop_details');
      if (shop == null || shop.name.isEmpty) {
        authNotifier.requireSetup();
      }
    } catch (_) {
      authNotifier.requireSetup();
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
