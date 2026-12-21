import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:doordeck_headless_sdk_flutter/models/assisted_register_ephemeral_key_response.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';
import 'verification_needed.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _loading = false;
  AssistedRegisterEphemeralKeyResponse? _response;
  String? _error;

  Future<void> _handleLogin() async {
    setState(() {
      _loading = true;
      _response = null;
      _error = null;
    });
    try {
      final response = await DoordeckHeadlessSdkFlutter.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (!mounted) return;
      setState(() {
        _response = response;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = describeError(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            TextField(
              key: const Key('loginEmail'),
              controller: _emailController,
              decoration: inputDecoration('Email'),
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('loginPassword'),
              controller: _passwordController,
              decoration: inputDecoration('Password'),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('loginSubmit'),
              onPressed: _loading ? null : _handleLogin,
              child: const Text('Submit'),
            ),
            const SizedBox(height: 12),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_response != null) VerificationNeeded(response: _response!, successMessage: 'Logged in'),
            if (_error != null) Text(_error!, style: errorTextStyle),
          ],
        ),
      ),
    );
  }
}
