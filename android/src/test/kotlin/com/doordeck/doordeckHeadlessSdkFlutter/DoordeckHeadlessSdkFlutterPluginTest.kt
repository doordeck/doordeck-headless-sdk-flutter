package com.doordeck.doordeckHeadlessSdkFlutter

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.test.Test
import org.mockito.Mockito

/*
 * Unit tests of the Kotlin side of the plugin that need no SDK: run them with
 * `./gradlew :doordeck_headless_sdk_flutter:testDebugUnitTest` in the `example/android/` directory
 * once the example app has been built.
 */
internal class DoordeckHeadlessSdkFlutterPluginTest {
    private val plugin = DoordeckHeadlessSdkFlutterPlugin()
    private val result: MethodChannel.Result = Mockito.mock(MethodChannel.Result::class.java)

    @Test
    fun onMethodCall_unknownMethod_isNotImplemented() {
        plugin.onMethodCall(MethodCall("getPlatformVersion", null), result)

        Mockito.verify(result).notImplemented()
    }

    @Test
    fun onMethodCall_missingArgument_isRejected() {
        plugin.onMethodCall(MethodCall("login", mapOf("email" to "user@example.com")), result)

        Mockito.verify(result).error("INVALID_ARGS", "Missing password", null)
    }

    @Test
    fun onMethodCall_invalidLockId_isRejected() {
        plugin.onMethodCall(MethodCall("unlockDevice", mapOf("lockId" to "not-a-uuid")), result)

        Mockito.verify(result).error("INVALID_ARGS", "Invalid lockId: not-a-uuid", null)
    }

    @Test
    fun onMethodCall_unknownApiEnvironment_isRejected() {
        plugin.onMethodCall(MethodCall("initialize", mapOf("apiEnvironment" to "MARS")), result)

        Mockito.verify(result).error("INVALID_ARGS", "Invalid apiEnvironment: MARS", null)
    }
}
