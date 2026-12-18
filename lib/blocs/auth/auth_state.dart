import 'package:equatable/equatable.dart';

/// Immutable states of the login state machine.
/// Equatable = states are compared by VALUE (props), so Bloc can tell
/// whether a new state is really different from the previous one.
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Nobody has tried to sign in yet.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Waiting for the (simulated) server.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Signed in.
class AuthSuccess extends AuthState {
  final String username;
  final String email;
  const AuthSuccess(this.username, this.email);

  @override
  List<Object?> get props => [username, email];
}

/// Sign in failed; `message` is shown to the user.
class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}
