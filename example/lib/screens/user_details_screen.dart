import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:doordeck_headless_sdk_flutter/models/user_details_response.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';

class UserDetailsScreen extends StatefulWidget {
  const UserDetailsScreen({super.key});

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  UserDetailsResponse? _userDetails;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserDetails();
  }

  Future<void> _fetchUserDetails() async {
    try {
      final result = await DoordeckHeadlessSdkFlutter.getUserDetails();
      if (!mounted) return;
      setState(() {
        _userDetails = result;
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

  Widget _field(String label, String value, {Key? key}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          SelectableText(value, key: key),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = _userDetails;
    return Scaffold(
      appBar: AppBar(title: const Text('User Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Text(_error!, key: const Key('userDetailsError'), style: errorTextStyle)
                : details == null
                    ? const Text('No user details available')
                    : Column(
                        key: const Key('userDetails'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _field('User ID', details.userId ?? 'N/A'),
                          _field('Email', details.email, key: const Key('userEmail')),
                          _field('Display name', details.displayName ?? 'N/A'),
                          _field('Public key', details.publicKey),
                          const SizedBox(height: 8),
                          Text(
                            details.emailVerified ? 'Email verified' : 'Email not verified',
                            style: details.emailVerified ? successTextStyle : errorTextStyle,
                          ),
                          Text(
                            details.certificateChainAboutToExpire
                                ? 'Certificate chain invalid or expired'
                                : 'Certificate chain valid',
                            style: details.certificateChainAboutToExpire ? errorTextStyle : successTextStyle,
                          ),
                          Text(
                            details.tokenAboutToExpire ? 'Auth token invalid or expired' : 'Auth token valid',
                            style: details.tokenAboutToExpire ? errorTextStyle : successTextStyle,
                          ),
                        ],
                      ),
      ),
    );
  }
}
