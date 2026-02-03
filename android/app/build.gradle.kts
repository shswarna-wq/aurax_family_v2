plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    // 🔥 Namespace එක සහ Application ID එක සමාන විය යුතුයි
    namespace = "com.aurax.family"
    compileSdk = 36 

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
        applicationId = "com.aurax.family"
        
        // 🔥 minSdk එක කෙලින්ම 23 දෙන්න. flutter.minSdkVersion සමහර වෙලාවට 21 ගන්නවා, 
        // ඒක අලුත් Google Sign-in ප්ලගින් එක්ක ගැටළු ඇති කරනවා.
        minSdk = flutter.minSdkVersion 
        
        targetSdk = 35 
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        multiDexEnabled = true 
    }

    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("debug")
            
            // ✅ Kotlin DSL (.kts) වලදී 'is' අනිවාර්යයි
            isMinifyEnabled = false
            isShrinkResources = false
        }
        getByName("debug") {
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // 🔥 Dependency Conflicts විසඳීමට ඇති හොඳම ක්‍රමය
    configurations.all {
        resolutionStrategy {
            force("androidx.browser:browser:1.8.0")
            force("androidx.core:core:1.13.1")
            force("androidx.core:core-ktx:1.13.1")
            force("androidx.activity:activity-ktx:1.9.3")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // 64k limit එක පනින එක වැලැක්වීමට සහ පරණ Android සපෝර්ට් කිරීමට
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.multidex:multidex:2.0.1")
}
