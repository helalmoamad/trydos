# Build Environment — Exact Versions That Work

This file lists **every version** used by this Flutter project, and **which file
sets it**. The project builds (debug and release APK) with exactly these
numbers. If your build fails with Java / Gradle / AGP errors, copy these values
and the build will work.

Read it in this order:

1. [Install these tools](#1-install-these-tools) — what to put on your machine.
2. [Set these values](#2-set-these-values-file-by-file) — what to edit in the project.
3. [Why the versions must match](#3-why-the-versions-must-match) — the rules.
4. [Known build errors and their fix](#4-known-build-errors-and-their-fix) — real
   errors this project hit, and the exact cause of each.
5. [Verify](#5-verify) — commands that prove the setup is right.

---

## 1. Install these tools

| Tool | Version | How to check |
|---|---|---|
| Flutter SDK | **3.47.0** (channel stable) | `flutter --version` |
| Dart SDK | **3.13.0** (ships with Flutter) | `flutter --version` |
| JDK for the build | **17** — Android Studio's bundled JBR (`17.0.6`) | `flutter doctor -v` → "Java version" |
| Gradle | **8.14.3** (wrapper — no manual install) | `cd android && ./gradlew -version` |
| Android Gradle Plugin (AGP) | **8.13.2** | set in the project, see below |
| Kotlin Gradle Plugin | **2.3.20** | set in the project, see below |
| Android SDK Platform | **android-36** | `flutter doctor -v` |
| Android SDK Build-Tools | **35.0.0** | Android Studio → SDK Manager |
| Android SDK Command-line Tools | **35.0.0** | Android Studio → SDK Manager |
| Android NDK | **28.2.13676358** | Android Studio → SDK Manager → NDK (Side by side) |

### The JDK is the most common cause of failure

There are usually **three** different Java installations on a developer machine,
and they are not the same one:

1. the `java` on your `PATH`,
2. the JDK that Android Studio bundles (JBR),
3. the JDK that Flutter is **configured** to use.

Only number 3 matters for `flutter build`. Flutter sets `JAVA_HOME` for Gradle
from its own configuration, so a `java -version` of 22 on your `PATH` means
nothing. Point Flutter at JDK 17:

```bash
# Windows
flutter config --jdk-dir="C:\Program Files\Android\Android Studio\jbr"

# macOS
flutter config --jdk-dir="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
```

Then confirm it:

```bash
flutter doctor -v
# • Java binary at: .../Android Studio/jbr/bin/java
#   This JDK is specified in your Flutter configuration.
# • Java version OpenJDK Runtime Environment (build 17.0.6+...)
```

**Do not install JDK 21 or 24 and point Flutter at it.** AGP 8.13 needs JDK 17
or newer, but the Android toolchain is tested on 17. Newer JDKs produce errors
that look unrelated to Java, such as missing plugin classes or Kotlin daemon
crashes.

---

## 2. Set these values — file by file

Everything below is already correct in this project. Change your friend's
project to match, file by file. Paths are from the repository root.

### 2.1 `android/gradle/wrapper/gradle-wrapper.properties`

This is the Gradle version. Nothing is installed manually — the wrapper
downloads it.

```properties
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-8.14.3-all.zip
```

### 2.2 `android/settings.gradle`

This is where AGP, Kotlin and the Google Services plugin versions are declared
for a modern Flutter project.

```gradle
plugins {
    id "dev.flutter.flutter-plugin-loader" version "1.0.0"
    id "com.android.application" version "8.13.2" apply false
    id "org.jetbrains.kotlin.android" version "2.3.20" apply false
    id "com.google.gms.google-services" version "4.4.2" apply false
}
```

### 2.3 `android/build.gradle` (project level)

```gradle
buildscript {
    ext.kotlin_version = '2.3.20'
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.android.tools.build:gradle:8.13.2'
        classpath 'com.google.gms:google-services:4.4.2'
    }
}
```

The same file also forces **every** module and **every** plugin package to the
same Java and compile versions. This matters: a Flutter app pulls in dozens of
plugin modules, and an old plugin that compiles against Java 8 or has no
`namespace` will break the whole build.

```gradle
subprojects { project ->
    afterEvaluate {
        if (project.plugins.hasPlugin("com.android.application") ||
                project.plugins.hasPlugin("com.android.library")) {

            project.android {
                compileSdk 36
                compileOptions {
                    sourceCompatibility JavaVersion.VERSION_17
                    targetCompatibility JavaVersion.VERSION_17
                }

                // Old libraries with no namespace break AGP 8. Give them one.
                if (project.android.hasProperty("namespace") &&
                        project.android.namespace == null) {
                    project.android.namespace = project.group
                }
            }

            // Kotlin 2.x: `kotlinOptions` is deprecated. Use compilerOptions.
            project.tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile)
                    .configureEach {
                compilerOptions {
                    jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
                }
            }
        }
    }
}
```

### 2.4 `android/app/build.gradle` (app module)

| Setting | Value | Note |
|---|---|---|
| `compileSdk` | `36` | must be >= the highest `compileSdk` any plugin asks for |
| `minSdk` | `24` | Flutter 3.47 default |
| `targetSdk` | `flutter.targetSdkVersion` (= 36) | let Flutter decide |
| `ndkVersion` | `flutter.ndkVersion` (= 28.2.13676358) | let Flutter decide |
| `sourceCompatibility` / `targetCompatibility` | `JavaVersion.VERSION_17` | |
| `coreLibraryDesugaringEnabled` | `true` | needed by `flutter_local_notifications` |
| Kotlin `jvmTarget` | `JVM_17` | must equal the Java target |

```gradle
android {
    namespace = "com.example.trydos"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    // AGP 9 removes `lintOptions`. The replacement is `lint`.
    lint {
        abortOnError = false
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
        coreLibraryDesugaringEnabled true
    }

    defaultConfig {
        applicationId = "com.your.app"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
}

// Kotlin 2.x: this block replaces `kotlinOptions` inside `android {}`.
kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

dependencies {
    implementation "org.jetbrains.kotlin:kotlin-stdlib-jdk7:2.3.20"
    implementation "com.google.android.material:material:1.12.0"
    implementation platform('com.google.firebase:firebase-bom:33.10.0')
    implementation 'com.google.firebase:firebase-analytics-ktx'
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'
}
```

Library versions in that block:

| Library | Version |
|---|---|
| `org.jetbrains.kotlin:kotlin-stdlib-jdk7` | `2.3.20` (same as the Kotlin plugin) |
| `com.google.android.material:material` | `1.12.0` |
| `com.google.firebase:firebase-bom` | `33.10.0` |
| `com.android.tools:desugar_jdk_libs` | `2.1.4` |
| `androidx.test:orchestrator` (tests only) | `1.4.2` |

### 2.5 `android/gradle.properties`

```properties
org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=2G -XX:+HeapDumpOnOutOfMemoryError -Dfile.encoding=UTF-8
android.useAndroidX=true
android.enableJetifier=true

org.gradle.parallel=false
org.gradle.caching=false
org.gradle.configureondemand=false
org.gradle.daemon=true
org.gradle.workers.max=4
kotlin.incremental=false

# Keep the old R class behaviour. Some plugins still rely on it.
android.nonTransitiveRClass=false

# Added by the Flutter migrator. Keep both `false` on Flutter 3.47.
android.builtInKotlin=false
android.newDsl=false
```

Two notes:

- `-Xmx4G` is not decoration. A Flutter app with many plugins runs out of
  Gradle heap with the 1.5G default, and the error you get is a confusing
  `Daemon disappeared` or `OutOfMemoryError: Metaspace`.
- `org.gradle.java.home` is **commented out on purpose**. Let Flutter pass the
  JDK (section 1). If you hardcode it here, `flutter config --jdk-dir` is
  ignored and the two can disagree.

### 2.6 `android/local.properties`

Not in git — every developer writes their own. Create it with your paths:

```properties
sdk.dir=C:\\Users\\<you>\\AppData\\Local\\Android\\Sdk
flutter.sdk=C:\\flutter
```

`flutter pub get` fills in the rest (`flutter.buildMode`, `flutter.versionName`,
`flutter.versionCode`).

### 2.7 `pubspec.yaml`

```yaml
environment:
  sdk: '>=3.8.0 <4.0.0'
```

---

## 3. Why the versions must match

These are not free choices. Each row is a hard requirement — breaking one gives
a build error that usually does **not** name the real cause.

| If you use | then you must have | because |
|---|---|---|
| AGP 8.13.x | Gradle **8.13+** | AGP declares a minimum Gradle version and fails at configuration time |
| AGP 8.x | JDK **17+** | AGP 8 is compiled for Java 17 bytecode; JDK 11 gives `Unsupported class file major version` |
| Kotlin 2.x | `kotlin { compilerOptions { jvmTarget } }` | `kotlinOptions` inside `android {}` is deprecated and removed |
| Gradle 9 (future) | no `project.buildDir`, no `lintOptions` | both are removed; use `layout.buildDirectory` and `lint` |
| `sourceCompatibility 17` | Kotlin `jvmTarget 17` | Java and Kotlin must emit the same bytecode version, or AGP stops with `Inconsistent JVM-target compatibility` |
| Flutter 3.47 | `compileSdk 36`, `minSdk 24` | Flutter's own plugins are built against these |
| `flutter_local_notifications` | `coreLibraryDesugaringEnabled true` + `desugar_jdk_libs` | the plugin uses `java.time`, which needs desugaring below API 26 |
| any Firebase plugin | `com.google.gms:google-services` + `google-services.json` | the plugin fails with `File google-services.json is missing` |

**The rule of thumb:** change versions in this order — JDK, then Gradle, then
AGP, then Kotlin. Never change AGP alone.

---

## 4. Known build errors and their fix

These are errors this project actually hit. Each one costs an hour of build time
to discover, so read them before you start.

### 4.1 `package dev.flutter.plugins.integration_test does not exist`

```
Execution failed for task ':app:compileReleaseJavaWithJavac'.
> GeneratedPluginRegistrant.java:139: error:
  package dev.flutter.plugins.integration_test does not exist
```

**Cause.** `GeneratedPluginRegistrant.java` is generated by Flutter. A release
build drops plugins that come from `dev_dependencies` (such as
`integration_test`), because their Android projects are not included in a
release build — so the class does not exist on the compile path. Flutter drops
them **once, before Gradle starts**. But `flutter pub get` writes the file
**without** dropping them. This is the Flutter tool's own source:

```dart
// `flutter packages get` inherently is neither a debug or release build,
// and since a future build (`flutter build apk`) will regenerate tooling
// anyway, we assume this is fine.
//
// It won't be if they do `flutter build --no-pub`, though.
const ignoreReleaseModeSinceItsNotABuildAndHopeItWorks = false;
```
— `flutter_tools/lib/src/commands/packages.dart`

So any `pub get` that runs **during** the build — the IDE runs one
automatically, or another terminal — puts the line back, and Gradle hits it an
hour later at the Java compile step. This is a **race**, which is why the same
command succeeds one day and fails the next.

**Fix.** Drop those registrations right before the release Java compile. Add
this at the end of `android/app/build.gradle`. It reads the plugin names from
`.flutter-plugins-dependencies`, so it also covers any dev dependency you add
later:

```gradle
def pluginsListFile = rootProject.file("../.flutter-plugins-dependencies")
def registrantFile = file("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java")

def stripDevDependencyPlugins = tasks.register("stripDevDependencyPluginsFromRegistrant") {
    doLast {
        if (!pluginsListFile.exists() || !registrantFile.exists()) {
            return
        }
        def android = new groovy.json.JsonSlurper().parse(pluginsListFile)?.plugins?.android
        if (android == null) {
            return
        }
        def devNames = android.findAll { it.dev_dependency == true }.collect { it.name }
        if (devNames.isEmpty()) {
            return
        }

        // One registration block in the generated file looks like this:
        //
        //     try {
        //       flutterEngine.getPlugins().add(new <class>());      <- commented out
        //     } catch (Exception e) {
        //       Log.e(TAG, "Error registering plugin <name>, <class>", e);
        //     }
        //
        // The Log.e line carries the plugin name; the add line is two lines
        // above it. An empty try with `catch (Exception e)` is valid Java.
        def lines = registrantFile.readLines()
        def touched = []
        lines.eachWithIndex { line, i ->
            devNames.each { name ->
                if (!line.contains("Error registering plugin ${name},") || i < 2) {
                    return
                }
                def target = lines[i - 2]
                if (target.contains("getPlugins().add(new ")) {
                    lines[i - 2] = target.replaceFirst(/(\s*)/, '$1// ')
                    touched << name
                }
            }
        }
        if (!touched.isEmpty()) {
            registrantFile.text = lines.join(System.lineSeparator()) + System.lineSeparator()
            logger.lifecycle("GeneratedPluginRegistrant: dropped dev-dependency plugins ${touched}")
        }
    }
}

tasks.configureEach { t ->
    if (t.name ==~ /compile.*ReleaseJavaWithJavac/) {
        t.dependsOn(stripDevDependencyPlugins)
    }
}
```

Only release Java compiles depend on it, so debug builds and integration tests
keep the plugin and still work.

### 4.2 A plugin fails to compile because a native library jumped a major version

```
Execution failed for task ':posthog_flutter:compileDebugKotlin'.
> Unresolved reference: PostHogOnFeatureFlags
```

**Cause.** A plugin asks for a native dependency with an **inclusive** upper
bound, like `com.posthog:posthog-android:[3.51.0,4.0.0]`. The day `4.0.0` is
published, Gradle picks it, and the plugin's Kotlin code does not compile
against the new major version. Nothing in your project changed.

**Fix.** Pin the native library below the next major version, in
`android/build.gradle`:

```gradle
subprojects {
    configurations.configureEach {
        resolutionStrategy.eachDependency { details ->
            if (details.requested.group == 'com.posthog' &&
                    details.requested.name == 'posthog-android') {
                details.useVersion '[3.51.0,4.0.0)'   // note: ) not ]
                details.because 'posthog_flutter 5.30.0 does not compile ' +
                        'against posthog-android 4.x'
            }
        }
    }
}
```

The same shape of fix works for any plugin with this problem — change the group
and name.

### 4.3 `validateSigningRelease` fails: keystore file not found

**Cause.** A CI pipeline usually decodes the keystore into a generated folder
such as `build/`. That folder is deleted by `flutter clean`, so the path is
empty on a developer machine and the release build stops.

**Fix.** Try the CI path, and fall back to a keystore next to the app module, in
`android/app/build.gradle`:

```gradle
signingConfigs {
    release {
        keyAlias System.getenv("ANDROID_KEY_ALIAS") ?: "upload"
        keyPassword System.getenv("ANDROID_KEY_PASSWORD") ?: "<your-key-password>"

        def ciKeystore = rootProject.file("../build/upload-keystore.jks")
        storeFile ciKeystore.exists() ? ciKeystore : file("upload-keystore.jks")

        storePassword System.getenv("ANDROID_KEYSTORE_PASSWORD") ?: "<your-store-password>"
    }
}
```

Keep the real passwords in environment variables or in
`android/key.properties`, and keep both the keystore and that file out of git.

### 4.4 `Namespace not specified` for a plugin you do not own

AGP 8 requires every Android library to declare a `namespace`. Old plugins do
not. You cannot edit a package in `.pub-cache`, so set it from the project — the
`subprojects` block in section 2.3 does this for every module at once.

### 4.5 `Inconsistent JVM-target compatibility detected`

Java is targeting one bytecode version and Kotlin another. Set both to 17:
`compileOptions` (section 2.4) and `kotlin { compilerOptions { jvmTarget } }`.
Make sure no plugin module is left out — again, the `subprojects` block covers
them all.

### 4.6 `Unsupported class file major version 6x`

Gradle is running on a JDK that is newer than it supports, or a plugin was built
for a newer JDK than Gradle's. Check which JVM Gradle actually uses:

```bash
cd android && ./gradlew -version     # look at "Daemon JVM"
```

If it is not JDK 17, fix it with `flutter config --jdk-dir` (section 1) and
delete any `org.gradle.java.home` line from `android/gradle.properties`.

---

## 5. Verify

Run these in order. Each one should pass before you try a release build — a
release build takes a long time, and you do not want to discover a version
problem at minute 60.

```bash
# 1. the toolchain Flutter will use
flutter --version          # Flutter 3.47.0 • Dart 3.13.0
flutter doctor -v          # Java version ... 17.0.6 ; Platform android-36

# 2. the JVM Gradle will use, and that the build scripts parse
cd android
./gradlew -version         # Gradle 8.14.3 ; Daemon JVM ... 17
./gradlew :app:help        # configures the project — proves the scripts are valid
cd ..

# 3. packages and generated code
flutter clean
flutter pub get

# 4. the fast build first
flutter build apk --debug

# 5. then the real one
flutter build apk --split-per-abi --release
```

**While a release build is running, do not run `flutter pub get` and do not let
your IDE run it.** See section 4.1. With the guard from 4.1 in place this is
safe, but without it an automatic `pub get` will waste the whole build.

---

## Summary table — one line per version

| What | Version | File that sets it |
|---|---|---|
| Flutter | 3.47.0 stable | installed SDK (`flutter.sdk` in `android/local.properties`) |
| Dart | 3.13.0 | ships with Flutter; constraint in `pubspec.yaml` → `environment.sdk: '>=3.8.0 <4.0.0'` |
| JDK | 17 (Android Studio JBR) | `flutter config --jdk-dir=...` |
| Gradle | 8.14.3 | `android/gradle/wrapper/gradle-wrapper.properties` |
| AGP | 8.13.2 | `android/settings.gradle` + `android/build.gradle` |
| Kotlin plugin | 2.3.20 | `android/settings.gradle` + `ext.kotlin_version` |
| Kotlin stdlib | 2.3.20 | `android/app/build.gradle` |
| google-services | 4.4.2 | `android/settings.gradle` + `android/build.gradle` |
| Java source/target | 17 | `android/app/build.gradle` + `android/build.gradle` |
| Kotlin jvmTarget | 17 | `kotlin { compilerOptions { ... } }` in both files |
| compileSdk | 36 | `android/app/build.gradle` + `android/build.gradle` |
| minSdk | 24 | `android/app/build.gradle` |
| targetSdk | 36 (`flutter.targetSdkVersion`) | `android/app/build.gradle` |
| NDK | 28.2.13676358 (`flutter.ndkVersion`) | `android/app/build.gradle` |
| Build-Tools | 35.0.0 | Android Studio SDK Manager |
| Command-line Tools | 35.0.0 | Android Studio SDK Manager |
| Firebase BOM | 33.10.0 | `android/app/build.gradle` |
| Material | 1.12.0 | `android/app/build.gradle` |
| desugar_jdk_libs | 2.1.4 | `android/app/build.gradle` |
| Gradle heap | 4 GB | `android/gradle.properties` |
