import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../styles/styles.dart';

/// The environment the example starts on. Pass `--dart-define=DOORDECK_API_ENV=staging` to start on staging.
const String _initialApiEnvironment = String.fromEnvironment('DOORDECK_API_ENV', defaultValue: 'prod');

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late ApiEnvironment _apiEnvironment = ApiEnvironment.values.firstWhere(
    (environment) => environment.name == _initialApiEnvironment,
    orElse: () => ApiEnvironment.prod,
  );
  bool _initialized = false;
  bool _switching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize(_apiEnvironment);
  }

  Future<void> _initialize(ApiEnvironment apiEnvironment, {bool logOutFirst = false}) async {
    setState(() {
      _apiEnvironment = apiEnvironment;
      _initialized = false;
      _switching = true;
      _error = null;
    });
    try {
      if (logOutFirst) {
        // The stored session belongs to the previous environment, which would reject its token.
        try {
          await DoordeckHeadlessSdkFlutter.logout();
        } catch (_) {
          // Nobody was logged in.
        }
      }
      await DoordeckHeadlessSdkFlutter.initialize(apiEnvironment: apiEnvironment);
      if (!mounted) return;
      setState(() {
        _initialized = true;
        _switching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = describeError(e);
        _switching = false;
      });
    }
  }

  Future<void> _logout() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await DoordeckHeadlessSdkFlutter.logout();
      messenger.showSnackBar(const SnackBar(content: Text('Logged out')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(e))));
    }
  }

  Widget _button(String label, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ElevatedButton(onPressed: _initialized ? onPressed : null, child: Text(label)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doordeck Headless SDK')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('API environment'),
            const SizedBox(height: 8),
            SegmentedButton<ApiEnvironment>(
              key: const Key('apiEnvironment'),
              segments: const [
                ButtonSegment(value: ApiEnvironment.prod, label: Text('Production')),
                ButtonSegment(value: ApiEnvironment.staging, label: Text('Staging')),
                ButtonSegment(value: ApiEnvironment.dev, label: Text('Dev')),
              ],
              selected: {_apiEnvironment},
              // One switch at a time.
              onSelectionChanged:
                  _switching ? null : (selection) => _initialize(selection.first, logOutFirst: true),
            ),
            const SizedBox(height: 8),
            if (_error != null)
              Text(_error!, style: errorTextStyle)
            else
              Text(
                _initialized ? 'SDK ready on ${_apiEnvironment.name}' : 'Initializing the SDK...',
                key: const Key('sdkStatus'),
              ),
            const SizedBox(height: 16),
            _button('Login', () => Navigator.pushNamed(context, '/login')),
            _button('Set Auth Token', () => Navigator.pushNamed(context, '/set-auth-token')),
            _button('Verification', () => Navigator.pushNamed(context, '/verification')),
            _button('See User Details', () => Navigator.pushNamed(context, '/user-details')),
            _button('Inspect Tile', () => Navigator.pushNamed(context, '/inspect-tile')),
            _button('Unlock Device', () => Navigator.pushNamed(context, '/unlock-device')),
            _button('Logout', _logout),
          ],
        ),
      ),
    );
  }
}
