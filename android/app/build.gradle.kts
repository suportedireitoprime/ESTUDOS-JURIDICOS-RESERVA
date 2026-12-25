plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase e push, preparo de 2026-12-24: sem google-services.json
// o Firebase nao inicializa e token nenhum nasce. Plugin so com o
// arquivo presente, vindo do secret da build ou da pasta local,
// para nao quebrar a build enquanto o arquivo nao entra.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456"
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
        // Chave publica restrita do Maps, nunca escrita no codigo.
        manifestPlaceholders["GOOGLE_MAPS_API_KEY"] =
            System.getenv("GOOGLE_MAPS_API_KEY") ?: ""
        manifestPlaceholders["APP_LABEL"] = "Estudos Jurídicos"
    }

    lint {
        checkReleaseBuilds = false
    }

    // Assinatura fixa de release. Antes era a chave debug, que o GitHub Actions
    // gera nova a cada build, e o Android recusava atualizar por cima.
    // Os valores vêm dos secrets do repositório, nunca do código.
    signingConfigs {
        create("release") {
            val keystorePath = System.getenv("ANDROID_KEYSTORE_PATH")
            if (!keystorePath.isNullOrBlank()) {
                storeFile = file(keystorePath)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
                storeType = "PKCS12"
            }
        }
    }

    buildTypes {
        debug {
            // Tempo real no Galaxy sem tocar no aplicativo oficial instalado.
            // O pacote separado evita downgrade e conflito de assinatura.
            applicationIdSuffix = ".teste"
            versionNameSuffix = "-teste"
            manifestPlaceholders["APP_LABEL"] = "Estudos Teste"
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = if (!System.getenv("ANDROID_KEYSTORE_PATH").isNullOrBlank()) {
                signingConfigs.getByName("release")
            } else {
                // Só para build local sem secrets. O workflow falha antes
                // se os secrets faltarem, para nunca entregar debug de novo.
                signingConfigs.getByName("debug")
            }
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    implementation("com.google.android.play:age-signals:0.0.6")
}


// O google-services.json oficial nao tem cliente para o pacote .teste.
// Sem desligar esta tarefa, o Gradle para antes de compilar o debug.
// Firebase e push podem ficar indisponiveis no teste; o aplicativo trata
// a falha e abre normalmente. Release continua usando o arquivo oficial.
tasks.configureEach {
    if (name == "processDebugGoogleServices") {
        enabled = false
    }
}
