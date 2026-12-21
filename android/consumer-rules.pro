# R8 rules applied to apps that use this plugin; the Doordeck SDK AAR ships none.

# The SDK replaces the platform BouncyCastle provider with its bundled one, which registers its
# algorithms (including the BKS key store that TLS needs) by class name.
-keep class org.bouncycastle.jcajce.provider.** { *; }
-keep class org.bouncycastle.jce.provider.** { *; }

# Tink, which the SDK uses, references Error Prone annotations that are only needed at compile time.
-dontwarn com.google.errorprone.annotations.**
