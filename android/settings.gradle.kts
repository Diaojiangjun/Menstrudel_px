pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        // 国内可直连镜像，避免依赖已关闭的 127.0.0.1:7897 代理
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

// 注：不再使用 dependencyResolutionManagement(PREFER_SETTINGS)。
// 该模式会忽略所有模块/插件自己声明的仓库，存在引入新“找不到依赖”的风险。
// 当前改用默认仓库策略：android/gradle.properties 中的 nonProxyHosts=* 已让本工程
// 绕过已关闭的 127.0.0.1:7897 代理，google()/mavenCentral() 可直连；
// Flutter 插件自动注入的 storage.googleapis.com/download.flutter.io（io.flutter 引擎产物）
// 在默认模式下正常生效。

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")
