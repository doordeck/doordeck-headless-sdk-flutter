import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinJvmCompile

buildscript {
    val kotlinVersion = "2.4.20"
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

// Native Doordeck SDK for Android. Keep it in step with doordeck_sdk_version in
// ios/doordeck_headless_sdk_flutter.podspec.
val doordeckSdkVersion = "2.16.0"

plugins {
    id("com.android.library")
}

// Flutter applies the Kotlin Android plugin to plugins itself, and AGP 9's built-in Kotlin
// registers the extension on its own; apply it here only when neither has done so.
if (extensions.findByName("kotlin") == null) {
    apply(plugin = "org.jetbrains.kotlin.android")
}

group = "com.doordeck.doordeckHeadlessSdkFlutter"
version = "0.0.0"

repositories {
    google()
    mavenCentral()
}

android {
    namespace = "com.doordeck.doordeckHeadlessSdkFlutter"

    // The Doordeck SDK AAR declares minCompileSdk 37.
    compileSdk = 37

    defaultConfig {
        // The Doordeck SDK requires API 26.
        minSdk = 26
        // The Doordeck SDK AAR ships no R8 rules of its own.
        consumerProguardFiles("consumer-rules.pro")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
        getByName("test") {
            java.srcDirs("src/test/kotlin")
        }
    }

    testOptions {
        unitTests {
            all {
                it.useJUnitPlatform()
                it.testLogging {
                    events("passed", "skipped", "failed", "standardOut", "standardError")
                    showStandardStreams = true
                }
            }
        }
    }
}

tasks.withType<KotlinJvmCompile>().configureEach {
    compilerOptions.jvmTarget.set(JvmTarget.JVM_17)
}

dependencies {
    implementation("com.doordeck.headless.sdk:doordeck-sdk-android:$doordeckSdkVersion")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")

    testImplementation("org.jetbrains.kotlin:kotlin-test")
    testImplementation("org.mockito:mockito-core:5.0.0")
}
