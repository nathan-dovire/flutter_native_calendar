group = "com.dovireinfotech.native_calendar"
version = "1.0"

// The host app supplies the Android Gradle Plugin and, on AGP 8 apps, Kotlin.
// No buildscript block, so the plugin never pins a toolchain version for the app.
plugins {
    id("com.android.library")
}

android {
    namespace = "com.dovireinfotech.native_calendar"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
        getByName("test") {
            java.srcDirs("src/test/kotlin")
        }
    }

    defaultConfig {
        // Lower than Flutter's default (24) on purpose, so the plugin never raises an app's minSdk.
        minSdk = 21
        consumerProguardFiles("consumer-rules.pro")
    }

    testOptions {
        unitTests {
            all {
                it.useJUnitPlatform()
                it.outputs.upToDateWhen { false }
                it.testLogging {
                    events("passed", "skipped", "failed", "standardOut", "standardError")
                    showStandardStreams = true
                }
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    testImplementation("org.jetbrains.kotlin:kotlin-test")
}
