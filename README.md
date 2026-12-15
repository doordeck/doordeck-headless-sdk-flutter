# doordeck_headless_sdk_flutter

## Overview
The `doordeck_headless_sdk_flutter` is a lightweight Flutter SDK built on top of the [Doordeck Headless SDK](https://github.com/doordeck/doordeck-headless-sdk) (version 2.16.0). This SDK provides a minimal interface for authentication and lock management, focusing on user-facing operations. It enables Flutter applications to authenticate users, manage authentication tokens, retrieve lock details, and unlock devices via Doordeck's platform.

## Installation

Add the plugin to your `pubspec.yaml`:

```yaml
dependencies:
  doordeck_headless_sdk_flutter: ${LATEST_VERSION}
```

Then run:

```bash
flutter pub get
```

The plugin requires Flutter 3.50.1 or higher (Dart 3.14).

### Android requirements
- `minSdk` 26 or higher.
- `compileSdk` 37 or higher: the Doordeck SDK declares it as its minimum compile SDK.
- Kotlin Gradle plugin 2.4 or higher (the Doordeck SDK is built with Kotlin 2.5), which the Flutter 3.50 templates already use.

### iOS requirements
- iOS 15.6 or higher.
- The plugin downloads the Doordeck SDK xcframework from `cdn.doordeck.com` during `pod install` and checks it against a pinned SHA-256, as the `DoordeckSDK` pod is no longer published.
- The xcframework has no `x86_64` simulator slice, so exclude `x86_64` from simulator builds. Flutter's `Generated.xcconfig` sets `EXCLUDED_ARCHS`, so set it after that include in `ios/Flutter/Debug.xcconfig` and `ios/Flutter/Release.xcconfig`:

```
#include "Generated.xcconfig"

EXCLUDED_ARCHS[sdk=iphonesimulator*] = i386 x86_64
```

## Usage

### Import the package

```dart
import 'package:doordeck_headless_sdk_flutter/doordeck_headless_sdk_flutter.dart';
```

## Initialization

#### `initialize({ApiEnvironment apiEnvironment = ApiEnvironment.prod})`
Initializes the native SDK against an API environment (`prod`, `staging` or `dev`). It is optional: without it, the first call initializes the SDK against production. Await it before any other call. Calling it again points the SDK at another environment: call `logout()` before switching, because the stored session belongs to the previous environment and the new one rejects its auth token.

```dart
await DoordeckHeadlessSdkFlutter.initialize(apiEnvironment: ApiEnvironment.staging);
```

> **One Doordeck SDK per app:** this plugin owns the app's single instance of the native Doordeck SDK, which can only be initialized once per process. Don't combine it in one app with another plugin that also initializes the Doordeck SDK, such as the UI plugin `doordeck_sdk_flutter`: whichever initializes second fails, or changes the environment of the other.

## Authentication Methods

#### `login(String email, String password)`
Logs the user in with their email and password, and registers this device's key. It will be kept in persistent storage. If the result has `requiresVerification`, call `verify` with the code sent to the user; if it has `requiresRetry`, too many codes were requested and the user has to try again later.

```dart
final result = await DoordeckHeadlessSdkFlutter.login("user@example.com", "password123");
```

---

#### `setAuthToken(String authToken)`
Sets an authentication token manually, and registers this device's key. It will be kept in persistent storage. The result is the same as `login`'s.

```dart
await DoordeckHeadlessSdkFlutter.setAuthToken("your-auth-token");
```

---

#### `verify(String code)`
Verifies an ephemeral key registration with a verification code. Upon successful verification, the user ID and authentication context are saved in persistent storage.

```dart
await DoordeckHeadlessSdkFlutter.verify("123456");
```

---

#### `logout()`
Logs out the current user and clears the stored authentication context, including removing the persistent storage for any info.

```dart
await DoordeckHeadlessSdkFlutter.logout();
```

## User Operations

#### `getUserDetails()`
Retrieves the user's details. `certificateChainAboutToExpire` and `tokenAboutToExpire` are `true` when the stored certificate chain or auth token is invalid or expired (the SDK refreshes the auth token first when it can).

```dart
final details = await DoordeckHeadlessSdkFlutter.getUserDetails();
print(details.email);
```

## Device and Tile Operations

#### `getLocksBelongingToTile(String tileId)`
Retrieves a list of locks associated with a specific tile.

```dart
final locks = await DoordeckHeadlessSdkFlutter.getLocksBelongingToTile("tile-uuid");
print(locks.deviceIds);
```

---

#### `unlockDevice(String lockId)`
Unlocks a device given its lock ID.

```dart
await DoordeckHeadlessSdkFlutter.unlockDevice("lock-uuid");
```

## Error Handling
Each method returns a `Future`. If an error occurs, it will throw a `PlatformException` containing a code (`LOGIN_ERROR`, `NEEDS_VERIFICATION_ERROR`, `VERIFY_ERROR`, `LOGOUT_ERROR`, `USER_DETAILS_ERROR`, `LOCKS_ERROR`, `UNLOCK_ERROR`, `INITIALIZE_ERROR`, or `INVALID_ARGS` for a missing argument or an ID that is not a UUID) and the SDK's message.

## Example
The [example](example) app exercises every call. It starts on production; pass `--dart-define=DOORDECK_API_ENV=staging` to start it on staging, or switch environment from its home screen.

## License
This SDK follows the Doordeck licensing agreement. Ensure compliance with Doordeck's API usage policies before integrating this SDK into your project.

## Support
For additional support, refer to the [Doordeck Developer Documentation](https://developer.doordeck.com/docs/#introduction).
