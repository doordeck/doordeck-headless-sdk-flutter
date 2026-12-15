import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('doordeck_headless_sdk_flutter');
  final calls = <MethodCall>[];
  Object? Function(MethodCall call) reply = (_) => null;

  setUp(() {
    calls.clear();
    reply = (_) => null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        return reply(call);
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('initialize sends the native environment name', () async {
    await DoordeckHeadlessSdkFlutter.initialize(apiEnvironment: ApiEnvironment.staging);
    await DoordeckHeadlessSdkFlutter.initialize();

    expect(calls.map((call) => call.method), ['initialize', 'initialize']);
    expect(calls[0].arguments, {'apiEnvironment': 'STAGING'});
    expect(calls[1].arguments, {'apiEnvironment': 'PROD'});
  });

  test('login sends the credentials and reads the key registration result', () async {
    reply = (_) => {'requiresVerification': true, 'requiresRetry': false};

    final response = await DoordeckHeadlessSdkFlutter.login('user@example.com', 'secret');

    expect(calls.single.method, 'login');
    expect(calls.single.arguments, {'email': 'user@example.com', 'password': 'secret'});
    expect(response.requiresVerification, isTrue);
    expect(response.requiresRetry, isFalse);
  });

  test('setAuthToken sends the token and tolerates a missing requiresRetry', () async {
    reply = (_) => {'requiresVerification': false};

    final response = await DoordeckHeadlessSdkFlutter.setAuthToken('token');

    expect(calls.single.method, 'setAuthToken');
    expect(calls.single.arguments, {'authToken': 'token'});
    expect(response.requiresVerification, isFalse);
    expect(response.requiresRetry, isFalse);
  });

  test('verify and logout', () async {
    await DoordeckHeadlessSdkFlutter.verify('123456');
    await DoordeckHeadlessSdkFlutter.logout();

    expect(calls.map((call) => call.method), ['verify', 'logout']);
    expect(calls[0].arguments, {'code': '123456'});
  });

  test('getUserDetails maps the native response', () async {
    reply = (_) => {
          'userId': '00000000-0000-0000-0000-000000000001',
          'certificateChainAboutToExpire': false,
          'tokenAboutToExpire': true,
          'publicKey': 'cHVibGlj',
          'email': 'user@example.com',
          'displayName': null,
          'emailVerified': true,
        };

    final details = await DoordeckHeadlessSdkFlutter.getUserDetails();

    expect(details.userId, '00000000-0000-0000-0000-000000000001');
    expect(details.certificateChainAboutToExpire, isFalse);
    expect(details.tokenAboutToExpire, isTrue);
    expect(details.publicKey, 'cHVibGlj');
    expect(details.email, 'user@example.com');
    expect(details.displayName, isNull);
    expect(details.emailVerified, isTrue);
  });

  test('getLocksBelongingToTile maps the native response', () async {
    reply = (_) => {
          'siteId': 'site',
          'tileId': 'tile',
          'deviceIds': ['lock-1', 'lock-2'],
        };

    final response = await DoordeckHeadlessSdkFlutter.getLocksBelongingToTile('tile');

    expect(calls.single.arguments, {'tileId': 'tile'});
    expect(response.siteId, 'site');
    expect(response.tileId, 'tile');
    expect(response.deviceIds, ['lock-1', 'lock-2']);
  });

  test('unlockDevice sends the lock id', () async {
    await DoordeckHeadlessSdkFlutter.unlockDevice('lock-1');

    expect(calls.single.method, 'unlockDevice');
    expect(calls.single.arguments, {'lockId': 'lock-1'});
  });

  test('native errors surface as PlatformException', () async {
    reply = (_) => throw PlatformException(code: 'UNLOCK_ERROR', message: 'HTTP 403 Forbidden');

    await expectLater(
      DoordeckHeadlessSdkFlutter.unlockDevice('lock-1'),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'UNLOCK_ERROR')),
    );
  });
}
