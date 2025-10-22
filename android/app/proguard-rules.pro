# Google ML Kit - Keep all ML Kit classes
-keep class com.google.mlkit.** { *; }
-keep interface com.google.mlkit.** { *; }

# Google ML Kit Text Recognition
-keep class com.google.mlkit.vision.text.** { *; }
-keep interface com.google.mlkit.vision.text.** { *; }

# Chinese Text Recognition
-keep class com.google.mlkit.vision.text.chinese.** { *; }
-keep interface com.google.mlkit.vision.text.chinese.** { *; }

# Devanagari Text Recognition
-keep class com.google.mlkit.vision.text.devanagari.** { *; }
-keep interface com.google.mlkit.vision.text.devanagari.** { *; }

# Japanese Text Recognition
-keep class com.google.mlkit.vision.text.japanese.** { *; }
-keep interface com.google.mlkit.vision.text.japanese.** { *; }

# Korean Text Recognition
-keep class com.google.mlkit.vision.text.korean.** { *; }
-keep interface com.google.mlkit.vision.text.korean.** { *; }

# Google Common Libraries
-keep class com.google.common.** { *; }
-keep interface com.google.common.** { *; }

# Protocol Buffers
-keep class com.google.protobuf.** { *; }
-keep interface com.google.protobuf.** { *; }

# Firebase
-keep class com.firebase.** { *; }
-keep class com.google.firebase.** { *; }
-keep interface com.google.firebase.** { *; }

# Android ML Kit Flutter Plugin
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep interface com.google_mlkit_commons.** { *; }
-keep interface com.google_mlkit_text_recognition.** { *; }

# Keep enums
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Suppress warnings
-dontwarn com.google.mlkit.**
-dontwarn com.google.common.**
-dontwarn com.google.protobuf.**
-dontwarn com.google.firebase.**