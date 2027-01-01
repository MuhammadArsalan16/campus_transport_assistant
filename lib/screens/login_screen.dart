import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class RegisterScreen extends LoginScreen {
  const RegisterScreen({super.key});
}

class _LoginState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  String email = '', password = '', message = '';
  bool busy = false;
  bool get register => widget is RegisterScreen;
  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      if (!AuthService.ready) {
        message = 'Firebase is unavailable. Use local mode on this device.';
        return;
      }
      await AuthService.submit(email, password, register);
      if (mounted && register) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      message = switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Check your email and password.',
        'weak-password' => 'Choose a stronger password.',
        'email-already-in-use' => 'Email already registered.',
        'network-request-failed' => 'Check your connection and retry.',
        _ => e.message ?? 'Sign in failed.',
      };
    } catch (_) {
      message = 'Unable to connect. Try again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Campus Transport')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.directions_bus_rounded,
                      size: 48,
                      color: Colors.teal,
                    ),
                    Text(
                      register ? 'Create account' : 'Welcome back',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (v) => email = v.trim(),
                      validator: (_) =>
                          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                          ? null
                          : 'Enter a valid email',
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      onChanged: (v) => password = v,
                      validator: (_) => password.length < 6
                          ? 'Use at least 6 characters'
                          : null,
                    ),
                    if (register) ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                        ),
                        obscureText: true,
                        validator: (v) =>
                            v != password ? 'Passwords do not match' : null,
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        message.isNotEmpty
                            ? message
                            : AuthService.ready
                            ? ''
                            : 'Local mode • Firebase unavailable',
                      ),
                    ),
                    FilledButton(
                      onPressed: busy ? null : submit,
                      child: Text(
                        busy
                            ? 'Please wait…'
                            : register
                            ? 'Register'
                            : 'Log in',
                      ),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => register
                                ? Navigator.pop(context)
                                : Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const RegisterScreen(),
                                    ),
                                  ),
                      child: Text(
                        register
                            ? 'Already registered? Log in'
                            : 'Create account',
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
