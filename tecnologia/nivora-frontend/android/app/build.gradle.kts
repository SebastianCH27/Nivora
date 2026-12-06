plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// La app conserva su funcionamiento sin Firebase; el alta explica que falta configurar.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:35.2.0"))
    implementation("com.google.firebase:firebase-messaging")
    testImplementation("junit:junit:4.13.2")
}

// La firma privada se conserva fuera del repositorio. El ayudante de entrega
// solicita la clave y la transmite solo al proceso de compilacion.
val almacenEntrega = providers.environmentVariable("NIVORA_ANDROID_ALMACEN").orNull
val aliasEntrega = providers.environmentVariable("NIVORA_ANDROID_ALIAS").orNull
val claveEntrega = providers.environmentVariable("NIVORA_ANDROID_CLAVE").orNull

android {
    namespace = "pe.nivora.nivora_frontend"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "pe.nivora.nivora_frontend"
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
    }

    signingConfigs {
        create("release") {
            storeFile = almacenEntrega?.let { file(it) }
            storeType = "PKCS12"
            keyAlias = aliasEntrega
            storePassword = claveEntrega
            keyPassword = claveEntrega
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// Debug y las comprobaciones sin APK siguen funcionando sin firma de entrega.
// Una compilacion release incompleta nunca debe producir un APK sin firmar.
tasks.configureEach {
    if (name == "preReleaseBuild") {
        doFirst {
            check(!almacenEntrega.isNullOrBlank() &&
                !aliasEntrega.isNullOrBlank() && !claveEntrega.isNullOrBlank()) {
                "Falta la firma de entrega. Ejecuta herramientas/CompilarEntregaAndroid.ps1."
            }
            check(file(almacenEntrega!!).isFile) {
                "No existe el almacen de firma Android configurado."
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
