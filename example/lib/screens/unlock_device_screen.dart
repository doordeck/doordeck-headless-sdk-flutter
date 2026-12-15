import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';

class UnlockDeviceScreen extends StatefulWidget {
  const UnlockDeviceScreen({super.key});

  @override
  State<UnlockDeviceScreen> createState() => _UnlockDeviceScreenState();
}

class _UnlockDeviceScreenState extends State<UnlockDeviceScreen> {
  final _lockIdController = TextEditingController();
  bool _loading = false;
  bool _success = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Opened from Inspect Tile with the lock to unlock.
    final lockId = ModalRoute.of(context)?.settings.arguments;
    if (lockId is String && _lockIdController.text.isEmpty) {
      _lockIdController.text = lockId;
    }
  }

  Future<void> _handleUnlockDevice() async {
    setState(() {
      _loading = true;
      _error = null;
      _success = false;
    });
    try {
      await DoordeckHeadlessSdkFlutter.unlockDevice(_lockIdController.text.trim());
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
      appBar: AppBar(title: const Text('Unlock Device')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            TextField(
              key: const Key('lockId'),
              controller: _lockIdController,
              decoration: inputDecoration('Lock ID'),
              autocorrect: false,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('unlock'),
              onPressed: _loading ? null : _handleUnlockDevice,
              child: const Text('Unlock'),
            ),
            const SizedBox(height: 12),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_success) const Text('Device Unlocked!', key: Key('unlockSuccess'), style: successTextStyle),
            if (_error != null) Text(_error!, style: errorTextStyle),
          ],
        ),
      ),
    );
  }
}
