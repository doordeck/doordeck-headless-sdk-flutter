import 'package:doordeck_headless_sdk_flutter/models/assisted_register_ephemeral_key_response.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';

/// What to do after `login` or `setAuthToken`, from the key registration result.
class VerificationNeeded extends StatelessWidget {
  const VerificationNeeded({super.key, required this.response, required this.successMessage});

  final AssistedRegisterEphemeralKeyResponse response;
  final String successMessage;

  @override
  Widget build(BuildContext context) {
    if (response.requiresRetry) {
      return const Text('Too many verification attempts, try again later', style: errorTextStyle);
    }
    if (!response.requiresVerification) {
      return Text('$successMessage, no verification required', key: const Key('noVerificationRequired'), style: successTextStyle);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Verification required: a code has been sent to the account email',
          key: Key('verificationRequired'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('enterCode'),
          onPressed: () => Navigator.pushReplacementNamed(context, '/verification'),
          child: const Text('Enter verification code'),
        ),
      ],
    );
  }
}
