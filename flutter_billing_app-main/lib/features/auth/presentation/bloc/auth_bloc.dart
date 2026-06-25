
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:google_sign_in/google_sign_in.dart';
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

    final existingUser = box.get(event.email);
    if (existingUser != null) {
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
      final googleUser = await GoogleSignIn.instance.authenticate();

      final idToken = googleUser.authentication.idToken;
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await _firebaseAuth.signInWithCredential(credential);

      final userModel = UserModel(
        name: googleUser.displayName ?? '',
        email: googleUser.email,
        password: '',
        phone: '',
        photoUrl: googleUser.photoUrl ?? '',
        authMethod: 'google',
      );

      final box = await Hive.openBox<UserModel>('users');
      await box.put('current_user', userModel);
      authNotifier.login();
      _checkNeedsSetup();
      emit(AuthState(isLoggedIn: true, user: userModel));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted ||
          e.code == GoogleSignInExceptionCode.uiUnavailable) {
        emit(state.copyWith(isLoading: false, error: 'Sign-in cancelled'));
      } else {
        emit(state.copyWith(
            isLoading: false,
            error: 'Google sign-in failed: ${e.description ?? e.code}'));
      }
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
      await GoogleSignIn.instance.signOut();
      await _firebaseAuth.signOut();
    } catch (_) {}
    authNotifier.logout();
    emit(const AuthState(isLoggedIn: false));
  }
}
