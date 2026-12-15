# Changelog

## Unreleased

- Native SDK moved from Doordeck Headless SDK 0.86 to 2.16.0 on Android and iOS. 2.16.0 no longer pins TLS certificates, so apps keep working when Doordeck's certificates change.
- New `DoordeckHeadlessSdkFlutter.initialize({ApiEnvironment apiEnvironment})` to choose the backend (`prod`, `staging` or `dev`). Without it the SDK is initialized against production, as before.
- New `AssistedRegisterEphemeralKeyResponse.requiresRetry`: too many verification codes were requested, try again later.

### Breaking changes

No method signature changed, but:

- The plugin requires Flutter 3.50.1 or higher (Dart 3.14).
- Android apps need `minSdk` 26, `compileSdk` 37 and the Kotlin Gradle plugin 2.4 or higher.
- iOS: the `DoordeckSDK` pod is no longer published, so `pod install` downloads the SDK xcframework from the Doordeck CDN and checks its SHA-256. It has no `x86_64` simulator slice: apps must exclude `x86_64` from simulator builds (see the README).
- `UserDetailsResponse.certificateChainAboutToExpire` and `tokenAboutToExpire` now report whether the certificate chain or auth token is invalid or expired: SDK 2.x has no "about to expire" check. `getUserDetails` refreshes an expired auth token when it can.
- `getLocksBelongingToTile` and `unlockDevice` fail with `INVALID_ARGS` when the ID is not a UUID, without calling the API.
- The native SDK is initialized on the first call, or by `initialize()`, instead of when the plugin is registered. Initialization fetches the server time, so the first call takes longer, and an initialization failure is reported by that call.

### Fixes

- Android: errors now carry the SDK's message (the message was empty and the exception could not be sent over the channel), missing arguments fail with `INVALID_ARGS` instead of crashing, and results are delivered on the platform thread.
