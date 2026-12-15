import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:doordeck_headless_sdk_flutter/models/tile_locks_response.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';

class InspectTileScreen extends StatefulWidget {
  const InspectTileScreen({super.key});

  @override
  State<InspectTileScreen> createState() => _InspectTileScreenState();
}

class _InspectTileScreenState extends State<InspectTileScreen> {
  final TextEditingController _tileIdController = TextEditingController();
  bool _loading = false;
  TileLocksResponse? _response;
  String? _error;

  Future<void> _handleInspectTile() async {
    setState(() {
      _loading = true;
      _error = null;
      _response = null;
    });
    try {
      final response = await DoordeckHeadlessSdkFlutter.getLocksBelongingToTile(_tileIdController.text.trim());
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
    final response = _response;
    return Scaffold(
      appBar: AppBar(title: const Text('Inspect Tile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            TextField(
              key: const Key('tileId'),
              controller: _tileIdController,
              decoration: inputDecoration('Tile ID'),
              autocorrect: false,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('inspectTile'),
              onPressed: _loading ? null : _handleInspectTile,
              child: const Text('Inspect'),
            ),
            const SizedBox(height: 12),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (response != null) ...[
              Text('Site: ${response.siteId}', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              const Text('DEVICES (tap one to unlock it):'),
              ...response.deviceIds.map(
                (deviceId) => ListTile(
                  key: Key('device-$deviceId'),
                  title: Text(deviceId, style: const TextStyle(fontSize: 13)),
                  trailing: const Icon(Icons.lock_open),
                  onTap: () => Navigator.pushNamed(context, '/unlock-device', arguments: deviceId),
                ),
              ),
            ],
            if (_error != null) Text(_error!, style: errorTextStyle),
          ],
        ),
      ),
    );
  }
}
