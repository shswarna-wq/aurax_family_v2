plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.aurax.family" // 🔥 කලින් තිබ්බ නම (Family කෑල්ල අයින් කළා)
    compileSdk = 35 

    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.aurax.family" // 🔥 මෙතනත් පරණ නමම දැම්මා
        minSdk = flutter.minSdkVersion // flutter.minSdkVersion වෙනුවට කෙලින්ම 23 දැම්මා (Safety)
        targetSdk = 35 
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        multiDexEnabled = true 
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // ============================================================
    // 🔥 PhD LEVEL FIX: FORCE OLDER STABLE LIBRARIES
    // මේ කොටස අනිවාර්යයෙන්ම තියෙන්න ඕනේ SDK 36 ලෙඩේ නොවෙන්න.
    // ============================================================
    configurations.all {
        resolutionStrategy {
            force("androidx.browser:browser:1.8.0")
            force("androidx.activity:activity:1.9.3")
            force("androidx.activity:activity-ktx:1.9.3")
            force("androidx.core:core:1.13.1")
            force("androidx.core:core-ktx:1.13.1")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.multidex:multidex:2.0.1")
}
