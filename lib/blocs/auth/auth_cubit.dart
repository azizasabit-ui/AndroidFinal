import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_state.dart';

export 'auth_state.dart';

/// LW12: asynchronous authentication state machine.
/// Cubit = a Bloc without events: the UI calls methods, the Cubit emits states.
class AuthCubit extends Cubit<AuthState> {
  static const validEmail = 'student@narxoz.kz';
  static const validPassword = '123456';

  final Duration _delay;

  AuthCubit({Duration delay = const Duration(milliseconds: 1500)})
      : _delay = delay,
        super(const AuthInitial());

  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return; // ignore double taps

    emit(const AuthLoading());
    await Future.delayed(_delay); // simulated network request
    if (isClosed) return;

    final mail = email.trim();
    if (mail.isEmpty || password.isEmpty) {
      emit(const AuthError('Please enter email and password'));
    } else if (!mail.contains('@')) {
      emit(const AuthError('Enter a valid email address'));
    } else if (mail.toLowerCase() == validEmail && password == validPassword) {
      emit(AuthSuccess(_usernameFrom(mail), mail));
    } else {
      emit(const AuthError('Invalid email or password'));
    }
  }

  void logout() => emit(const AuthInitial());

  String _usernameFrom(String email) {
    final name = email.split('@').first;
    return name.isEmpty ? 'User' : name[0].toUpperCase() + name.substring(1);
  }
}
