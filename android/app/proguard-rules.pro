# Flutter & KasKita Release R8 / ProGuard Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep flutter_local_notifications & Gson/reflection models
-keep class com.dexterous.** { *; }
-keep class androidx.biometric.** { *; }
-keep class com.example.kaskita.OtaFileProvider { *; }

# Keep AndroidX Security / EncryptedSharedPreferences / Tink
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# Optional Play Core deferred components referenced by Flutter engine (unused)
-dontwarn com.google.android.play.core.**

# Google ML Kit Text Recognition (only Latin script is used; suppress unused script warnings)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
