# Keep all TensorFlow Lite classes
-keep class org.tensorflow.lite.** { *; }

# Keep GPU delegate classes
-keep class org.tensorflow.lite.gpu.** { *; }

# Keep NNAPI delegate classes
-keep class org.tensorflow.lite.nnapi.** { *; }

# TensorFlow Lite
-keep class org.tensorflow.** { *; }
-dontwarn org.tensorflow.**

# Keep GPU Delegate classes
-keep class org.tensorflow.lite.gpu.** { *; }
-dontwarn org.tensorflow.lite.gpu.**


# Keep native methods (required by TFLite)
-keepclasseswithmembers class * {
    native <methods>;
}

# Optional: Keep all model files if referenced via reflection
-keep class com.example.grocer_ai.** { *; }
