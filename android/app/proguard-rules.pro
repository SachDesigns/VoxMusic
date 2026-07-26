# Keep audio_service, audioplayers, on_audio_query and Flutter plugins for reflection/JNI in release builds
-keep class com.ryanheise.audioservice.** { *; }
-keep class xyz.luan.audioplayers.** { *; }
-keep class com.lucasjosino.on_audio_query.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.vox.music.** { *; }
-dontwarn com.ryanheise.audioservice.**
-dontwarn xyz.luan.audioplayers.**
