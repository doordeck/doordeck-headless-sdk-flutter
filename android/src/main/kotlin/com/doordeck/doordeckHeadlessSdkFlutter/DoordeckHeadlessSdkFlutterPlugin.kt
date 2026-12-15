package com.doordeck.doordeckHeadlessSdkFlutter

import com.doordeck.multiplatform.sdk.Doordeck
import com.doordeck.multiplatform.sdk.KDoordeckFactory
import com.doordeck.multiplatform.sdk.config.SdkConfig
import com.doordeck.multiplatform.sdk.model.data.ApiEnvironment
import com.doordeck.multiplatform.sdk.model.data.LockOperations
import com.doordeck.multiplatform.sdk.model.responses.AssistedRegisterEphemeralKeyResponse
import com.doordeck.multiplatform.sdk.model.responses.TileLocksResponse
import com.doordeck.multiplatform.sdk.model.responses.UserDetailsResponse
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.util.Base64
import java.util.UUID

/** DoordeckHeadlessSdkFlutterPlugin */
class DoordeckHeadlessSdkFlutterPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private var scope: CoroutineScope? = null

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, CHANNEL_NAME)
        channel.setMethodCallHandler(this)
        scope = MainScope()
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        scope?.cancel()
        scope = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        // Arguments are checked here, before any work is scheduled.
        try {
            handle(call, result)
        } catch (exception: InvalidArgumentException) {
            result.error(INVALID_ARGS, exception.message, null)
        }
    }

    private fun handle(call: MethodCall, result: Result) {
        when (call.method) {
            "initialize" -> {
                val apiEnvironment = call.requireString("apiEnvironment").toApiEnvironment()
                // Selected here, on the platform thread, so calls made after this one use the
                // environment even if they reach the SDK before the initialization finishes.
                DoordeckSdk.selectApiEnvironment(apiEnvironment)
                respond(result, "INITIALIZE_ERROR") {
                    DoordeckSdk.get()
                    null
                }
            }
            "login" -> {
                val email = call.requireString("email")
                val password = call.requireString("password")
                respond(result, "LOGIN_ERROR") {
                    val sdk = DoordeckSdk.get()
                    sdk.setKeyPairIfNeeded()
                    sdk.accountless().login(email, password)
                    withErrorCode("NEEDS_VERIFICATION_ERROR") { sdk.assistedRegisterEphemeralKey() }
                }
            }
            "setAuthToken" -> {
                val authToken = call.requireString("authToken")
                respond(result, "NEEDS_VERIFICATION_ERROR") {
                    val sdk = DoordeckSdk.get()
                    sdk.setKeyPairIfNeeded()
                    sdk.contextManager().setCloudAuthToken(authToken)
                    sdk.assistedRegisterEphemeralKey()
                }
            }
            "verify" -> {
                val code = call.requireString("code")
                respond(result, "VERIFY_ERROR") {
                    DoordeckSdk.get().account().verifyEphemeralKeyRegistration(code)
                    null
                }
            }
            "logout" -> respond(result, "LOGOUT_ERROR") {
                DoordeckSdk.get().account().logout()
                null
            }
            "getUserDetails" -> respond(result, "USER_DETAILS_ERROR") {
                val sdk = DoordeckSdk.get()
                val contextManager = sdk.contextManager()
                val response = sdk.account().getUserDetails()
                response.toNativeMap(
                    userId = contextManager.getUserId()?.toString(),
                    certificateChainAboutToExpire = contextManager.isCertificateChainInvalidOrExpired(),
                    tokenAboutToExpire = contextManager.isCloudAuthTokenInvalidOrExpired(false),
                )
            }
            "getLocksBelongingToTile" -> {
                val tileId = call.requireUuid("tileId")
                respond(result, "LOCKS_ERROR") {
                    DoordeckSdk.get().tiles().getLocksBelongingToTile(tileId).toNativeMap()
                }
            }
            "unlockDevice" -> {
                val lockId = call.requireUuid("lockId")
                respond(result, "UNLOCK_ERROR") {
                    DoordeckSdk.get().lockOperations().unlock(
                        LockOperations.UnlockOperation(LockOperations.BaseOperation(lockId = lockId))
                    )
                    null
                }
            }
            else -> result.notImplemented()
        }
    }

    /**
     * Runs [block] off the main thread and replies on it: Flutter requires [Result] to be
     * completed on the platform thread, and the channel codec can only encode plain values,
     * so failures are reported as strings rather than as the exception itself.
     */
    private fun respond(result: Result, errorCode: String, block: suspend () -> Any?) {
        val scope = scope ?: return result.error(errorCode, "The plugin is detached from the engine", null)
        scope.launch {
            try {
                val value = withContext(Dispatchers.IO) { block() }
                result.success(value)
            } catch (exception: CancellationException) {
                throw exception
            } catch (exception: Throwable) {
                val code = (exception as? CodedException)?.code ?: errorCode
                val cause = (exception as? CodedException)?.cause ?: exception
                result.error(code, cause.message ?: cause.toString(), cause.javaClass.simpleName)
            }
        }
    }

    /** Reports a failure in [block] with [code] instead of the call's own error code. */
    private suspend fun <T> withErrorCode(code: String, block: suspend () -> T): T = try {
        block()
    } catch (exception: CancellationException) {
        throw exception
    } catch (exception: Throwable) {
        throw CodedException(code, exception)
    }

    private fun Doordeck.setKeyPairIfNeeded() {
        val contextManager = contextManager()
        if (!contextManager.isKeyPairValid()) {
            contextManager.setKeyPair(crypto().generateKeyPair())
        }
    }

    private suspend fun Doordeck.assistedRegisterEphemeralKey() =
        helper().assistedRegisterEphemeralKey().toNativeMap()

    private fun MethodCall.requireString(name: String): String =
        argument<String>(name) ?: throw InvalidArgumentException("Missing $name")

    private fun MethodCall.requireUuid(name: String): UUID {
        val value = requireString(name)
        return try {
            UUID.fromString(value)
        } catch (_: IllegalArgumentException) {
            throw InvalidArgumentException("Invalid $name: $value")
        }
    }

    private fun String.toApiEnvironment(): ApiEnvironment =
        ApiEnvironment.entries.firstOrNull { it.name.equals(this, ignoreCase = true) }
            ?: throw InvalidArgumentException("Invalid apiEnvironment: $this")

    private fun AssistedRegisterEphemeralKeyResponse.toNativeMap() = mapOf(
        "requiresVerification" to requiresVerification,
        "requiresRetry" to requiresRetry,
    )

    private fun TileLocksResponse.toNativeMap() = mapOf(
        "siteId" to siteId.toString(),
        "tileId" to tileId.toString(),
        "deviceIds" to deviceIds.map { it.toString() },
    )

    private fun UserDetailsResponse.toNativeMap(
        userId: String?,
        certificateChainAboutToExpire: Boolean,
        tokenAboutToExpire: Boolean,
    ) = mapOf(
        "userId" to userId,
        "certificateChainAboutToExpire" to certificateChainAboutToExpire,
        "tokenAboutToExpire" to tokenAboutToExpire,
        // The SDK parses the key into a java.security.PublicKey; send its X.509 (SPKI) DER
        // form as base64, which is the string the API returns and what iOS passes through.
        "publicKey" to Base64.getEncoder().encodeToString(publicKey.encoded),
        "email" to email,
        "displayName" to displayName,
        "emailVerified" to emailVerified,
    )

    private class InvalidArgumentException(message: String) : IllegalArgumentException(message)

    private class CodedException(val code: String, cause: Throwable) : Exception(cause)

    private companion object {
        const val CHANNEL_NAME = "doordeck_headless_sdk_flutter"
        const val INVALID_ARGS = "INVALID_ARGS"
    }
}

/**
 * The SDK can be initialized once per process, and a process can host several Flutter engines,
 * so every plugin instance shares this one.
 */
internal object DoordeckSdk {
    private val mutex = Mutex()

    @Volatile
    private var instance: Doordeck? = null

    @Volatile
    private var apiEnvironment: ApiEnvironment = ApiEnvironment.PROD

    /** The shared SDK, initialized on first use against the selected environment (production by default). */
    suspend fun get(): Doordeck = instance ?: mutex.withLock { instance ?: create() }

    /** Guards [apiEnvironment] together with the environment of [instance]. */
    private val environmentLock = Any()

    /** Selects the environment for the SDK, pointing the running SDK at it if there is one. */
    fun selectApiEnvironment(apiEnvironment: ApiEnvironment) {
        synchronized(environmentLock) {
            this.apiEnvironment = apiEnvironment
            instance?.contextManager()?.setApiEnvironment(apiEnvironment)
        }
    }

    private suspend fun create(): Doordeck {
        val sdk = KDoordeckFactory.initialize(SdkConfig.Builder().setApiEnvironment(apiEnvironment).build())
        // Another environment may have been selected while this one was initializing: publish the
        // instance and apply the latest selection atomically, so neither can overwrite the other.
        synchronized(environmentLock) {
            instance = sdk
            sdk.contextManager().setApiEnvironment(apiEnvironment)
        }
        return sdk
    }
}
