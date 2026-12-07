import java.util.Properties
import java.io.FileInputStream

// Per-tenant signing. Each flavor may have its own key.<flavor>.properties in
// android/ (pagariya keeps the legacy unsuffixed key.properties) pointing at
// its own keystore. Missing file/blank storeFile = that flavor isn't signed
// yet and release builds fall back to the debug key (see productFlavors).
fun loadKeystoreProperties(fileName: String): Properties? {
    val file = rootProject.file(fileName)
    if (!file.exists()) return null
    val props = Properties()
    props.load(FileInputStream(file))
    if (props.getProperty("storeFile").isNullOrEmpty()) return null
    return props
}

val flavorKeystoreFiles = mapOf(
    "pagariya" to "key.properties",
    "myneedmart" to "key.myneedmart.properties",
    "grahakpeth" to "key.grahakpeth.properties",
    "sansarpariwar" to "key.sansarpariwar.properties",
    "shreemegamart" to "key.shreemegamart.properties",
    "demo" to "key.demo.properties",
    "avantilowprice" to "key.avantilowprice.properties",
    "aayushi" to "key.aayushi.properties",
)

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.patelrmart.app"
    compileSdk = 36
    ndkVersion = "28.0.13004108"
    
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        // Enable core library desugaring
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.patelrmart.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    // Per-flavor signing configs — only created when that tenant's keystore
    // properties file exists (see flavorKeystoreFiles above).
    signingConfigs {
        flavorKeystoreFiles.forEach { (flavorName, propsFileName) ->
            val props = loadKeystoreProperties(propsFileName)
            if (props != null) {
                create(flavorName) {
                    storeFile = file(props.getProperty("storeFile"))
                    storePassword = props.getProperty("storePassword")
                    keyAlias = props.getProperty("keyAlias")
                    keyPassword = props.getProperty("keyPassword")
                }
            }
        }
    }

    // One flavor per white-label tenant. applicationId is each tenant's
    // unique install/store identity; resValue("app_name") drives the
    // launcher label via AndroidManifest's android:label="@string/app_name".
    // signingConfig here is what release builds use (buildTypes.release
    // below deliberately leaves signingConfig unset so this isn't
    // overridden) — falls back to the debug key when the tenant has no
    // keystore yet, same as the previous single-tenant behaviour.
    // `pagariya` keeps the original applicationId so the existing Play
    // Store listing/installs keep updating in place.
    flavorDimensions += "tenant"
    productFlavors {
        // appLinkPathPrefix fills the App Links intent-filter's
        // android:pathPrefix (see AndroidManifest.xml) with this tenant's
        // own project code, so each app only ever claims its own promo
        // page (ecomadmin.shalviadvision.com/<projectcode>), never another
        // tenant's. Every flavor needs a value here regardless of signing
        // status — the manifest placeholder must resolve for any flavor to
        // build at all; only tenants with a real (non-debug) keystore can
        // actually get the link verified, see
        // Universal_admin_panel/public/.well-known/assetlinks.json.
        create("pagariya") {
            dimension = "tenant"
            applicationId = "com.patelrmart.app"
            resValue("string", "app_name", "Pagariya Mart")
            signingConfig = signingConfigs.findByName("pagariya") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET5677"
        }
        create("myneedmart") {
            dimension = "tenant"
            applicationId = "com.myneedmart.androidapp"
            resValue("string", "app_name", "My Need Mart")
            signingConfig = signingConfigs.findByName("myneedmart") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET6978"
        }
        create("grahakpeth") {
            dimension = "tenant"
            applicationId = "com.grahakpeth.androidapp"
            resValue("string", "app_name", "Grahak Peth")
            signingConfig = signingConfigs.findByName("grahakpeth") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET9575"
        }
        create("sansarpariwar") {
            dimension = "tenant"
            applicationId = "com.sansarpariwar.androidapp"
            resValue("string", "app_name", "Sansar Pariwar")
            signingConfig = signingConfigs.findByName("sansarpariwar") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET6602"
        }
        create("shreemegamart") {
            dimension = "tenant"
            applicationId = "com.shreemegamart.androidapp"
            resValue("string", "app_name", "Shree Mega Mart")
            signingConfig = signingConfigs.findByName("shreemegamart") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET2690"
        }
        // Internal test/demo tenant (RET0001, a data clone of Shree Mega
        // Mart) — own applicationId so it installs alongside a real tenant
        // app on the same test device instead of overwriting it. Signed
        // with its own release keystore (key.demo.properties) so it can be
        // handed out as a demo build; google-services.json for this flavor
        // is a placeholder (project_number 000000000000) — push
        // notifications don't work on this flavor until a real Firebase
        // app is registered for this applicationId.
        create("demo") {
            dimension = "tenant"
            applicationId = "com.shalviretail.androidapp"
            resValue("string", "app_name", "Demo Store")
            signingConfig = signingConfigs.findByName("demo") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET0001"
        }
        // Avanti Low Price (RET6585), onboarded 2026-11-29. Real release
        // keystore (key.avantilowprice.properties) and real
        // google-services.json (avanti-low-price Firebase project) — see
        // src/avantilowprice/README.md for the service-account JSON step
        // push notifications still need.
        create("avantilowprice") {
            dimension = "tenant"
            applicationId = "com.avantilowprice.androidapp"
            resValue("string", "app_name", "Avanti Low Price")
            signingConfig = signingConfigs.findByName("avantilowprice") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET6585"
        }
        // Aayushi Super Shoppy (RET4782), onboarded 2026-12-07. Client's own
        // release keystore (key.aayushi.properties) and real
        // google-services.json (aayushi-super-shoppy Firebase project) — see
        // src/aayushi/README.md for the service-account JSON step push
        // notifications still need. Project.status is 'inactive' in
        // Universal_Control (see scripts/seed_projects.js) — not live yet.
        create("aayushi") {
            dimension = "tenant"
            applicationId = "com.aayushi.androidapp"
            resValue("string", "app_name", "Aayushi Super Shoppy")
            signingConfig = signingConfigs.findByName("aayushi") ?: signingConfigs.getByName("debug")
            manifestPlaceholders["appLinkPathPrefix"] = "/RET4782"
        }
    }

    buildTypes {
        getByName("debug") {
            signingConfig = signingConfigs.getByName("debug")
            isDebuggable = true
            isMinifyEnabled = false
        }

        getByName("release") {
            // No signingConfig assignment here on purpose — each flavor
            // above sets its own, and buildType would otherwise win the
            // merge and stomp every flavor's real signing key.
            //
            // R8/resource shrinking were off across every flavor, which is
            // why Play Console warned "no deobfuscation file associated
            // with this App Bundle" — there was nothing generating one.
            // proguard-rules.pro carries the extra keep rules R8 needs
            // beyond what each plugin's own consumer-rules.pro supplies.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            isDebuggable = false
        }
    }
}

dependencies {
    // Core library desugaring dependency - Updated to required version
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Multidex support for large apps
    implementation("androidx.multidex:multidex:2.0.1")
    
    // Facebook SDK for Android
    implementation("com.facebook.android:facebook-android-sdk:latest.release")
    implementation("com.facebook.android:facebook-marketing:latest.release")
}
   
flutter {
    source = "../.."
}