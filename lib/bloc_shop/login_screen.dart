import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_cubit.dart';
import 'bloc_catalog_screen.dart';

/// LW12 - Screen 1: login with BlocConsumer.
///   listener -> one-time side effects (SnackBar, navigation)
///   builder  -> what is drawn on screen (button or spinner)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => context.read<AuthCubit>().login(_email.text, _password.text);

  void _fillDemo() {
    _email.text = AuthCubit.validEmail;
    _password.text = AuthCubit.validPassword;
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: BlocConsumer<AuthCubit, AuthState>(
        // ---------- side effects: run ONCE per state change ----------
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
                content: Text(state.message),
              ));
          } else if (state is AuthSuccess) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const BlocCatalogScreen()),
            );
          }
        },
        // ---------- widgets: rebuilt for every state ----------
        builder: (context, state) {
          final loading = state is AuthLoading;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.storefront, size: 72, color: primary),
                    const SizedBox(height: 12),
                    const Text('THREADLY Enterprise',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Sign in to open the BLoC shop',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    const SizedBox(height: 28),
                    TextField(
                      key: const ValueKey('login-email'),
                      controller: _email,
                      enabled: !loading,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('login-password'),
                      controller: _password,
                      enabled: !loading,
                      obscureText: _hidePassword,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(_hidePassword
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setState(
                              () => _hidePassword = !_hidePassword),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 52,
                      child: loading
                          ? const Center(child: CircularProgressIndicator())
                          : FilledButton(
                              key: const ValueKey('login-button'),
                              onPressed: _submit,
                              child: const Text('Sign in',
                                  style: TextStyle(fontSize: 16)),
                            ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: loading ? null : _fillDemo,
                      child: const Text('Fill demo account'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Demo: ${AuthCubit.validEmail} / ${AuthCubit.validPassword}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
