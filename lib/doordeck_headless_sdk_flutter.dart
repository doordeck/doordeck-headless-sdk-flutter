import 'package:doordeck_headless_sdk_flutter/models/api_environment.dart';
import 'package:doordeck_headless_sdk_flutter/models/assisted_register_ephemeral_key_response.dart';
import 'package:doordeck_headless_sdk_flutter/models/tile_locks_response.dart';
import 'package:doordeck_headless_sdk_flutter/models/user_details_response.dart';

import 'doordeck_headless_sdk_flutter_platform_interface.dart';

export 'package:doordeck_headless_sdk_flutter/models/api_environment.dart';

class DoordeckHeadlessSdkFlutter {
  /// Initializes the native SDK against [apiEnvironment].
  ///
  /// Optional: without it, the first call initializes the SDK against [ApiEnvironment.prod].
  /// Await it before any other call. Calling it again points the SDK at another environment:
  /// call [logout] before switching, because the stored session belongs to the previous
  /// environment and the new one rejects its auth token.
  ///
  /// This plugin owns the app's single instance of the native Doordeck SDK, which can only be
  /// initialized once per process. Don't combine it in one app with another plugin that also
  /// initializes the Doordeck SDK, such as `doordeck_sdk_flutter`: whichever initializes second
  /// fails, or changes the environment of the other.
  static Future<void> initialize({
    ApiEnvironment apiEnvironment = ApiEnvironment.prod,
  }) {
    return DoordeckHeadlessSdkFlutterPlatform.instance.initialize(apiEnvironment);
  }

  static Future<AssistedRegisterEphemeralKeyResponse> login(
    String email,
    String password,
  ) {
    return DoordeckHeadlessSdkFlutterPlatform.instance.login(email, password);
  }

  static Future<AssistedRegisterEphemeralKeyResponse> setAuthToken(
    String authToken,
  ) {
    return DoordeckHeadlessSdkFlutterPlatform.instance.setAuthToken(authToken);
  }

  static Future<UserDetailsResponse> getUserDetails() {
    return DoordeckHeadlessSdkFlutterPlatform.instance.getUserDetails();
  }

  static Future<void> verify(String code) {
    return DoordeckHeadlessSdkFlutterPlatform.instance.verify(code);
  }

  static Future<void> logout() {
    return DoordeckHeadlessSdkFlutterPlatform.instance.logout();
  }

  static Future<TileLocksResponse> getLocksBelongingToTile(String tileId) {
    return DoordeckHeadlessSdkFlutterPlatform.instance.getLocksBelongingToTile(tileId);
  }

  static Future<void> unlockDevice(String lockId) {
    return DoordeckHeadlessSdkFlutterPlatform.instance.unlockDevice(lockId);
  }
}
