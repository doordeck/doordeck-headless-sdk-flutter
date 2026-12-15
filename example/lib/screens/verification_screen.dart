import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _codeController = TextEditingController();
  bool _loading = false;
  bool _success = false;
  String? _error;

  Future<void> _handleVerification() async {
    setState(() {
      _loading = true;
      _success = false;
      _error = null;
    });
    try {
      await DoordeckHeadlessSdkFlutter.verify(_codeController.text.trim());
      if (!mounted) return;
      setState(() {
        _success = true;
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
      appBar: AppBar(title: const Text('Verification')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            TextField(
              key: const Key('verificationCode'),
              controller: _codeController,
              decoration: inputDecoration('Verification Code'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('verificationSubmit'),
              onPressed: _loading ? null : _handleVerification,
              child: const Text('Submit'),
            ),
            const SizedBox(height: 12),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_success) const Text('Verification successful!', key: Key('verificationSuccess'), style: successTextStyle),
            if (_error != null) Text(_error!, style: errorTextStyle),
          ],
        ),
      ),
    );
  }
}
