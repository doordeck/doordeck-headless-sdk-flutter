# doordeck_headless_sdk_flutter_example

Demonstrates how to use the doordeck_headless_sdk_flutter plugin. Every screen calls the plugin's public API:

- Home: picks the API environment (`initialize`) and logs out (`logout`).
- Login (`login`) and Set Auth Token (`setAuthToken`): register the device key and say whether a verification code is needed.
- Verification (`verify`): completes the key registration with the code sent by email.
- User Details (`getUserDetails`).
- Inspect Tile (`getLocksBelongingToTile`): tap a device to open it in Unlock Device.
- Unlock Device (`unlockDevice`).

## Running

```bash
flutter run
```

The app starts on production. To start it on staging:

```bash
flutter run --dart-define=DOORDECK_API_ENV=staging
```
