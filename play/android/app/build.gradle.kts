import com.android.build.api.artifact.SingleArtifact
import groovy.json.JsonSlurper
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

// One version for the page and both shells: 1.2.3 becomes 10203, which every later version must exceed.
val appVersion = (JsonSlurper().parse(rootDir.resolve("../package.json")) as Map<*, *>)["version"] as String
val web = rootDir.resolve("../dist/web")

android {
    namespace = "org.novrin.clankeep"
    compileSdk = 35
    buildToolsVersion = "34.0.0"

    defaultConfig {
        applicationId = "org.novrin.clankeep"
        minSdk = 29
        targetSdk = 35
        versionName = appVersion
        versionCode = appVersion.split(".").map(String::toInt).let { (a, b, c) -> a * 10000 + b * 100 + c }
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        manifestPlaceholders["label"] = "Clan Keep"
    }
    // A release comes out unsigned. The workflow signs it in a job of its own, so that no build script ever sees the key.
    buildTypes {
        release { isMinifyEnabled = false }
        // To be tried on a phone before a release: the same app beside the real one, under a name of its own. It is signed with this computer's test key.
        create("trial") {
            initWith(getByName("release"))
            applicationIdSuffix = ".trial"
            versionNameSuffix = "-test"
            signingConfig = signingConfigs.getByName("debug")
            matchingFallbacks += "release"
            manifestPlaceholders["label"] = "Clan Keep Test"
        }
    }
    // This one check, brought along by androidx.lifecycle, crashes in this version of the build tools. It looks at LiveData, which the app does not use.
    lint { disable += "NullSafeMutableLiveData" }
    sourceSets["main"].assets.srcDir(web)
    // The village for the pictures. A release does not contain it.
    sourceSets["debug"].assets.srcDir(rootDir.resolve("../test/demo"))

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin { compilerOptions { jvmTarget.set(JvmTarget.JVM_17) } }

val page by tasks.registering {
    val index = web.resolve("index.html")
    doLast { check(index.exists()) { "No page yet: run `node tools/build.ts` in play/ first" } }
}
tasks.named("preBuild") { dependsOn(page) }

// The libraries have manifests too: what comes out of all of them together may not ask for any permission.
androidComponents.onVariants { variant ->
    val name = variant.name.replaceFirstChar(Char::uppercase)
    val merged = variant.artifacts.get(SingleArtifact.MERGED_MANIFEST)
    val noPermissions = tasks.register("check${name}Permissions") {
        inputs.file(merged)
        doLast {
            val found = Regex("<(uses-)?permission[^>]*>").findAll(merged.get().asFile.readText()).map { it.value }.toList()
            check(found.isEmpty()) { "The app must not have permissions: $found" }
        }
    }
    tasks.matching { it.name == "assemble$name" }.configureEach { dependsOn(noPermissions) }
}

dependencies {
    implementation("androidx.activity:activity:1.10.1")
    implementation("androidx.core:core-ktx:1.16.0")
    // The same versions as in Novrin Fold
    implementation("androidx.lifecycle:lifecycle-runtime:2.9.4")
    implementation("androidx.savedstate:savedstate:1.3.2")
    implementation("androidx.collection:collection:1.5.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    testImplementation("junit:junit:4.13.2")
    androidTestImplementation("androidx.test:core:1.5.0")
    androidTestImplementation("androidx.test:monitor:1.8.0")
    androidTestImplementation("androidx.test:runner:1.5.2")
    androidTestImplementation("androidx.test.ext:junit:1.1.5")
}
