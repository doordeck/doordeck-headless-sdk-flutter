import Flutter
import UIKit
import DoordeckSDK

public class DoordeckHeadlessSdkFlutterPlugin: NSObject, FlutterPlugin {

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "doordeck_headless_sdk_flutter", binaryMessenger: registrar.messenger())
    let instance = DoordeckHeadlessSdkFlutterPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]

    switch call.method {
    case "initialize":
      guard let name = args?["apiEnvironment"] as? String,
            let apiEnvironment = Self.apiEnvironment(named: name) else {
        result(Self.invalidArgs("Missing or invalid apiEnvironment"))
        return
      }
      respond(result, errorCode: "INITIALIZE_ERROR", before: {
        DoordeckSdkHolder.selectApiEnvironment(apiEnvironment)
      }) { _ in nil }

    case "login":
      guard let email = args?["email"] as? String,
            let password = args?["password"] as? String else {
        result(Self.invalidArgs("Missing email or password"))
        return
      }
      respond(result, errorCode: "LOGIN_ERROR") { sdk in
        try Self.setKeyPairIfNeeded(sdk)
        _ = try await sdk.accountless().login(email: email, password: password)
        do {
          return try await Self.assistedRegisterEphemeralKey(sdk)
        } catch {
          throw CodedError(code: "NEEDS_VERIFICATION_ERROR", underlying: error)
        }
      }

    case "setAuthToken":
      guard let token = args?["authToken"] as? String else {
        result(Self.invalidArgs("Missing authToken"))
        return
      }
      respond(result, errorCode: "NEEDS_VERIFICATION_ERROR") { sdk in
        try Self.setKeyPairIfNeeded(sdk)
        sdk.contextManager().setCloudAuthToken(token: token)
        return try await Self.assistedRegisterEphemeralKey(sdk)
      }

    case "verify":
      guard let code = args?["code"] as? String else {
        result(Self.invalidArgs("Missing code"))
        return
      }
      respond(result, errorCode: "VERIFY_ERROR") { sdk in
        _ = try await sdk.account().verifyEphemeralKeyRegistration(code: code, publicKey: nil, privateKey: nil)
        return nil
      }

    case "logout":
      respond(result, errorCode: "LOGOUT_ERROR") { sdk in
        try await sdk.account().logout()
        return nil
      }

    case "getUserDetails":
      respond(result, errorCode: "USER_DETAILS_ERROR") { sdk in
        let response = try await sdk.account().getUserDetails()
        let contextManager = sdk.contextManager()
        let tokenAboutToExpire = try await contextManager.isCloudAuthTokenInvalidOrExpired(checkServerInvalidation: false)
        return response.toNativeMap(
          userId: contextManager.getUserId()?.doordeckString,
          certificateChainAboutToExpire: contextManager.isCertificateChainInvalidOrExpired(),
          tokenAboutToExpire: tokenAboutToExpire.boolValue
        )
      }

    case "getLocksBelongingToTile":
      guard let tileId = args?["tileId"] as? String else {
        result(Self.invalidArgs("Missing tileId"))
        return
      }
      guard let tileUuid = UUID(uuidString: tileId) else {
        result(Self.invalidArgs("Invalid tileId: \(tileId)"))
        return
      }
      respond(result, errorCode: "LOCKS_ERROR") { sdk in
        try await sdk.tiles().getLocksBelongingToTile(tileId: tileUuid).toNativeMap()
      }

    case "unlockDevice":
      guard let lockId = args?["lockId"] as? String else {
        result(Self.invalidArgs("Missing lockId"))
        return
      }
      guard let lockUuid = UUID(uuidString: lockId) else {
        result(Self.invalidArgs("Invalid lockId: \(lockId)"))
        return
      }
      respond(result, errorCode: "UNLOCK_ERROR") { sdk in
        let now = Date()
        let baseOperation = LockOperations.BaseOperation(
          userId: nil,
          userCertificateChain: nil,
          userPrivateKey: nil,
          lockId: lockUuid,
          notBefore: now,
          issuedAt: now,
          expiresAt: now.addingTimeInterval(60),
          jti: UUID()
        )
        let unlockOperation = LockOperations.UnlockOperation(baseOperation: baseOperation, directAccessEndpoints: nil)
        try await sdk.lockOperations().unlock(unlockOperation: unlockOperation)
        return nil
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Runs `block` against the shared SDK and replies on the main thread, which Flutter requires.
  ///
  /// The tasks start on the main actor in the order the calls arrive, so whatever `before` sets
  /// (the API environment) is in place before any later call reaches the SDK.
  private func respond(
    _ result: @escaping FlutterResult,
    errorCode: String,
    before: (@MainActor () -> Void)? = nil,
    _ block: @escaping (Doordeck) async throws -> Any?
  ) {
    Task { @MainActor in
      before?()
      do {
        let sdk = try await DoordeckSdkHolder.sdk()
        result(try await block(sdk))
      } catch let coded as CodedError {
        let message = coded.underlying.localizedDescription
        result(FlutterError(code: coded.code, message: message, details: message))
      } catch {
        result(FlutterError(code: errorCode, message: error.localizedDescription, details: error.localizedDescription))
      }
    }
  }

  /// A failure to report with `code` instead of the call's own error code.
  private struct CodedError: Error {
    let code: String
    let underlying: Error
  }

  private static func setKeyPairIfNeeded(_ sdk: Doordeck) throws {
    if !sdk.contextManager().isKeyPairValid() {
      let keyPair = try sdk.crypto().generateKeyPair()
      sdk.contextManager().setKeyPair(publicKey: keyPair.public_, privateKey: keyPair.private_)
    }
  }

  private static func assistedRegisterEphemeralKey(_ sdk: Doordeck) async throws -> NSDictionary {
    try await sdk.helper().assistedRegisterEphemeralKey(publicKey: nil, privateKey: nil).toNativeMap()
  }

  private static func apiEnvironment(named name: String) -> ApiEnvironment? {
    switch name.uppercased() {
    case "DEV": return ApiEnvironment.dev
    case "STAGING": return ApiEnvironment.staging
    case "PROD": return ApiEnvironment.prod
    default: return nil
    }
  }

  private static func invalidArgs(_ message: String) -> FlutterError {
    FlutterError(code: "INVALID_ARGS", message: message, details: nil)
  }
}

/// The SDK can be initialized once per process, and a process can host several Flutter engines,
/// so every plugin instance shares this one. Only touched on the main actor.
@MainActor
private enum DoordeckSdkHolder {
  private static var apiEnvironment: ApiEnvironment = ApiEnvironment.prod
  private static var instance: Doordeck?
  private static var initialization: Task<Doordeck, Error>?

  /// The shared SDK, initialized on first use against the selected environment (production by default).
  static func sdk() async throws -> Doordeck {
    if let instance = instance {
      return instance
    }
    if let initialization = initialization {
      return try await initialization.value
    }
    let selected = apiEnvironment
    let task = Task<Doordeck, Error> {
      let sdkConfig = try SdkConfig.Builder()
        .setApiEnvironment(apiEnvironment: selected)
        .build()
      return try await KDoordeckFactory().initialize(sdkConfig: sdkConfig)
    }
    initialization = task
    do {
      let sdk = try await task.value
      instance = sdk
      initialization = nil
      // In case another environment was selected while this one was initializing.
      sdk.contextManager().setApiEnvironment(apiEnvironment: apiEnvironment)
      return sdk
    } catch {
      // Let a later call try again.
      initialization = nil
      throw error
    }
  }

  /// Selects the environment for the SDK, pointing the running SDK at it if there is one.
  static func selectApiEnvironment(_ apiEnvironment: ApiEnvironment) {
    self.apiEnvironment = apiEnvironment
    instance?.contextManager().setApiEnvironment(apiEnvironment: apiEnvironment)
  }
}

// MARK: - Doordeck model extensions

extension AssistedRegisterEphemeralKeyResponse {
  func toNativeMap() -> NSDictionary {
    return [
      "requiresVerification": requiresVerification,
      "requiresRetry": requiresRetry
    ]
  }
}

extension TileLocksResponse {
  func toNativeMap() -> NSDictionary {
    return [
      "siteId": siteId.doordeckString,
      "tileId": tileId.doordeckString,
      "deviceIds": deviceIds.map { $0.doordeckString }
    ]
  }
}

extension UserDetailsResponse {
  func toNativeMap(userId: String?, certificateChainAboutToExpire: Bool, tokenAboutToExpire: Bool) -> NSDictionary {
    return [
      "userId": userId as Any,
      "certificateChainAboutToExpire": certificateChainAboutToExpire,
      "tokenAboutToExpire": tokenAboutToExpire,
      "publicKey": publicKey,
      "email": email,
      "displayName": displayName as Any,
      "emailVerified": emailVerified
    ]
  }
}

extension UUID {
  /// Lowercase, as the API and the Android plugin send IDs; `uuidString` is uppercase.
  var doordeckString: String { uuidString.lowercased() }
}
