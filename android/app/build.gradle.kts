import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// 厂商凭证在构建时注入，例如：
//   ./gradlew assembleRelease -PGETUI_APPID=xxx -PXIAOMI_APP_ID=xxx -PXIAOMI_APP_KEY=xxx
// 也可写进 ~/.gradle/gradle.properties。推送凭证缺失时 App 仍可构建；
// 小米推送与账号登录共用开放平台的应用 AppID。
fun pushProperty(name: String): String =
    (project.findProperty(name) as String?) ?: System.getenv(name) ?: ""

android {
    namespace = "com.virtheart.hostbox"
//    compileSdk = flutter.compileSdkVersion
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.virtheart.hostbox"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // 只发布 64 位 ARM 设备：去掉模拟器用的 x86_64 与老旧 32 位 armeabi-v7a。
        // 语音识别模型继续内置，不改为按需下载。
        ndk {
            abiFilters.clear()
            abiFilters.add("arm64-v8a")
        }
        manifestPlaceholders.putAll(
            mapOf(
                "GETUI_APPID" to pushProperty("GETUI_APPID"),
                "GETUI_APP_ID" to pushProperty("GETUI_APPID"),
                "XIAOMI_APP_ID" to pushProperty("XIAOMI_APP_ID"),
                "XIAOMI_APP_KEY" to pushProperty("XIAOMI_APP_KEY"),
                "XIAOMI_ACCOUNT_DEBUG" to "false",
                "MEIZU_APP_ID" to "",
                "MEIZU_APP_KEY" to "",
                "HUAWEI_APP_ID" to "",
                "OPPO_APP_KEY" to pushProperty("OPPO_APP_KEY"),
                "OPPO_APP_SECRET" to pushProperty("OPPO_APP_SECRET"),
                "VIVO_APP_ID" to pushProperty("VIVO_APP_ID"),
                "VIVO_APP_KEY" to pushProperty("VIVO_APP_KEY"),
            )
        )
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        debug {
            manifestPlaceholders["XIAOMI_ACCOUNT_DEBUG"] = "true"
        }
        release {
            signingConfig = signingConfigs.getByName("release")
            manifestPlaceholders["XIAOMI_ACCOUNT_DEBUG"] = "false"
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.getui:gtsdk:3.3.16.0")
    implementation("com.getui:gtc:3.3.4.0")
    implementation("com.getui.opt:xmp:3.3.7")
    implementation("com.assist-v3:oppo:3.6.0")
    implementation("com.assist-v3:vivo:3.3.0")
    implementation("com.google.code.gson:gson:2.6.2")
    implementation("commons-codec:commons-codec:1.6")
    implementation("com.android.support:support-annotations:28.0.0")
    implementation("com.xiaomi.ecosys:account:1.3.0")
}
