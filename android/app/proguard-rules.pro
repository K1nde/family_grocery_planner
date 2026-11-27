# Keep Flutter engine & plugin registration entrypoints
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep app MainActivity & platform channel entrypoint
-keep class com.K1nde.family_grocery_planner.MainActivity { *; }

# Keep plugins without consumer ProGuard rules
-keep class com.csdcorp.speech_to_text.** { *; }
-keep class io.flutter.plugins.googlesignin.** { *; }

# Keep Firebase App Check (Play Integrity) & Play Core classes
-keep class com.google.firebase.appcheck.** { *; }
-keep class com.google.android.play.core.** { *; }

# Keep @Keep annotated classes & members
-keep @androidx.annotation.Keep class * { *; }
-keepclassmembers class * {
    @androidx.annotation.Keep *;
}
-keep @com.google.android.gms.common.annotation.KeepName class * { *; }

# Preserve source/line mapping for deobfuscating stack traces with mapping.txt
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
