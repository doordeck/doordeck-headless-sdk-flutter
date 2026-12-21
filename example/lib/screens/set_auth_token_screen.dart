import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:doordeck_headless_sdk_flutter/models/assisted_register_ephemeral_key_response.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';
import 'verification_needed.dart';

class SetAuthTokenScreen extends StatefulWidget {
  const SetAuthTokenScreen({super.key});

  @override
  State<SetAuthTokenScreen> createState() => _SetAuthTokenScreenState();
}

class _SetAuthTokenScreenState extends State<SetAuthTokenScreen> {
  final TextEditingController _tokenController = TextEditingController();

  bool _loading = false;
  AssistedRegisterEphemeralKeyResponse? _response;
  String? _error;

  Future<void> _handleSetAuthToken() async {
    setState(() {
      _loading = true;
      _response = null;
      _error = null;
    });
    try {
      final response = await DoordeckHeadlessSdkFlutter.setAuthToken(_tokenController.text.trim());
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
      appBar: AppBar(title: const Text('Set Auth Token')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            TextField(
              key: const Key('authToken'),
              controller: _tokenController,
              decoration: inputDecoration('Auth Token'),
              obscureText: true,
              autocorrect: false,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('authTokenSubmit'),
              onPressed: _loading ? null : _handleSetAuthToken,
              child: const Text('Submit'),
            ),
            const SizedBox(height: 12),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_response != null) VerificationNeeded(response: _response!, successMessage: 'Token set'),
            if (_error != null) Text(_error!, style: errorTextStyle),
          ],
        ),
      ),
    );
  }
}
