# Flutter 发布构建混淆保留规则
# Dart 代码由 Flutter 工具链单独编译，不受 R8 影响；以下仅保护 Android (Java/Kotlin) 侧。

# Flutter 引擎与原生通道
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class androidx.annotation.** { *; }

# 保留原生 Activity / 小组件（按实际包名）
-keep class com.px.zhixu.** { *; }

# 保留带 @Keep 注解的类/成员
-keep @androidx.annotation.Keep class * { *; }
-keepclasseswithmembers class * { @androidx.annotation.Keep <methods>; }
-keepclasseswithmembers class * { @androidx.annotation.Keep <fields>; }

# 序列化 / Parcelable
-keep class * implements android.os.Parcelable { *; }
-keepclassmembers class * implements android.os.Parcelable { *; }
