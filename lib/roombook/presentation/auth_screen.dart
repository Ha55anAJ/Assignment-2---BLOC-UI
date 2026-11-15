import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'home_screen.dart';
import 'providers.dart';

class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(accountProvider)
        .when(
          loading: () => const _SessionStatus(),
          error: (_, _) => _SessionStatus(
            message: 'Could not check your session.',
            retry: () => ref.invalidate(accountProvider),
          ),
          data: (account) {
            if (account == null) return const AuthScreen();
            final profile = studentProvider(account.uid);
            return ref
                .watch(profile)
                .when(
                  loading: () => const _SessionStatus(),
                  error: (_, _) => _SessionStatus(
                    message: 'Could not load your profile.',
                    retry: () => ref.invalidate(profile),
                    signOut: ref.read(sessionProvider).signOut,
                  ),
                  data: (student) => student == null
                      ? AuthScreen(
                          key: ValueKey(account.uid),
                          finishProfile: true,
                        )
                      : HomeScreen(
                          key: ValueKey(student.uid),
                          student: student,
                        ),
                );
          },
        );
  }
}

class _SessionStatus extends StatelessWidget {
  const _SessionStatus({this.message, this.retry, this.signOut});

  final String? message;
  final VoidCallback? retry;
  final VoidCallback? signOut;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: message == null
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message!),
                TextButton(onPressed: retry, child: const Text('Retry')),
                if (signOut != null)
                  TextButton(onPressed: signOut, child: const Text('Sign out')),
              ],
            ),
    ),
  );
}

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.finishProfile = false});

  final bool finishProfile;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final session = ref.read(sessionProvider);
    try {
      if (widget.finishProfile) {
        await session.saveProfile(_name.text.trim());
      } else {
        await session.authenticate(
          email: _email.text.trim(),
          password: _password.text,
          name: _register ? _name.text.trim() : null,
        );
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'invalid-credential' => 'Check your email and password.',
        'email-already-in-use' => 'An account already uses this email.',
        'weak-password' => 'Choose a stronger password.',
        'network-request-failed' => 'Check your internet connection.',
        _ => 'Could not sign in or create an account. Try again.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your profile. Try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showName = widget.finishProfile || _register;
    final title = widget.finishProfile
        ? 'Finish your profile'
        : (_register ? 'Create an account' : 'Sign in');
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          foregroundColor: theme.colorScheme.onPrimaryContainer,
                          child: const Icon(
                            Icons.local_library_outlined,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'IBA RoomBook',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      const Text('Book a study room at the IBA library.'),
                      const SizedBox(height: 28),
                      Text(title, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 16),
                      if (showName) ...[
                        TextFormField(
                          controller: _name,
                          enabled: !_busy,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          maxLength: 60,
                          decoration: const InputDecoration(labelText: 'Name'),
                          validator: (value) =>
                              value!.trim().isEmpty ? 'Enter your name.' : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (!widget.finishProfile) ...[
                        TextFormField(
                          controller: _email,
                          enabled: !_busy,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'IBA email',
                          ),
                          validator: (value) =>
                              RegExp(
                                r'^[^\s@]+@([a-z0-9-]+\.)*iba\.edu\.pk$',
                                caseSensitive: false,
                              ).hasMatch(value!.trim())
                              ? null
                              : 'Use your IBA email address.',
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          enabled: !_busy,
                          obscureText: true,
                          autofillHints: [
                            _register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Password',
                          ),
                          validator: (value) => value!.length < 6
                              ? 'Enter at least 6 characters.'
                              : null,
                          onFieldSubmitted: (_) {
                            if (!_busy) _submit();
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Text(
                          _busy
                              ? 'Please wait…'
                              : (widget.finishProfile ? 'Save profile' : title),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () {
                                if (widget.finishProfile) {
                                  ref.read(sessionProvider).signOut();
                                } else {
                                  setState(() => _register = !_register);
                                }
                              },
                        child: Text(
                          widget.finishProfile
                              ? 'Sign out'
                              : (_register
                                    ? 'Back to sign in'
                                    : 'Create an account'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
