#!/usr/bin/env bash
set -e

mkdir -p .github/workflows app/src/main/kotlin/com/chromaforge/app/ui/theme app/src/main/res/values app/src/main/res/xml app/src/test/kotlin/com/chromaforge/app core-engine/src/main/cpp/engine core-engine/src/main/cpp/render core-engine/src/main/cpp/jni core-engine/src/main/kotlin/com/chromaforge/engine core-engine/src/test/kotlin/com/chromaforge/engine

cat > settings.gradle.kts << 'EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = "ChromaForge"
include(":app")
include(":core-engine")
EOF

cat > build.gradle.kts << 'EOF'
plugins {
    id("com.android.application") version "8.5.2" apply false
    id("com.android.library") version "8.5.2" apply false
    id("org.jetbrains.kotlin.android") version "2.0.20" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.0.20" apply false
}
EOF

cat > gradle.properties << 'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
org.gradle.parallel=true
android.useAndroidX=true
android.nonTransitiveRClass=true
EOF

cat > .gitignore << 'EOF'
*.iml
.gradle
/local.properties
/.idea
.DS_Store
/build
/captures
.externalNativeBuild
.cxx
*.apk
*.aab
*.keystore
EOF

cat > README.md << 'EOF'
# ChromaForge
Phase 0 scaffold.
EOF

cat > .github/workflows/android.yml << 'EOF'
name: Build APK
on: [push, workflow_dispatch]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { distribution: temurin, java-version: '17' }
      - run: |
          cd /tmp
          wget -q https://services.gradle.org/distributions/gradle-8.7-bin.zip
          unzip -q gradle-8.7-bin.zip
          echo "/tmp/gradle-8.7/bin" >> $GITHUB_PATH
      - uses: android-actions/setup-android@v3
      - run: |
          yes | sdkmanager --licenses >/dev/null || true
          sdkmanager --install "platform-tools" "platforms;android-35" "build-tools;35.0.0" "cmake;3.22.1" "ndk;26.3.11579264"
      - run: gradle :app:assembleDebug --no-daemon --stacktrace
      - uses: actions/upload-artifact@v4
        with:
          name: chromaforge-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
EOF

cat > app/build.gradle.kts << 'EOF'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}
android {
    namespace = "com.chromaforge.app"
    compileSdk = 35
    defaultConfig { applicationId = "com.chromaforge.app"; minSdk = 26; targetSdk = 34; versionCode = 1; versionName = "0.1.0" }
    buildFeatures { compose = true }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    kotlinOptions { jvmTarget = "17" }
}
dependencies {
    implementation(project(":core-engine"))
    implementation(platform("androidx.compose:compose-bom:2024.09.02"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.activity:activity-compose:1.9.2")
    implementation("androidx.core:core-ktx:1.13.1")
}
EOF

cat > app/proguard-rules.pro << 'EOF'
-keepclasseswithmembernames class * { native <methods>; }
-keep class com.chromaforge.engine.** { *; }
EOF

cat > app/src/main/AndroidManifest.xml << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-feature android:glEsVersion="0x00030000" android:required="true" />
    <application android:label="ChromaForge" android:theme="@android:style/Theme.Material.NoActionBar">
        <activity android:name=".MainActivity" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

cat > app/src/main/kotlin/com/chromaforge/app/MainActivity.kt << 'EOF'
package com.chromaforge.app
import android.os.Bundle
import android.opengl.GLSurfaceView
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.chromaforge.engine.EngineApi
class MainActivity : ComponentActivity() {
    override fun onCreate(s: Bundle?) { super.onCreate(s); setContent { Content() } }
}
@Composable fun Content() {
    Column(Modifier.fillMaxSize().padding(16.dp)) {
        Text("ChromaForge Phase 0")
        Text(EngineApi.getEngineVersion())
        AndroidView(Modifier.fillMaxWidth().height(400.dp), factory = { ctx -> GLSurfaceView(ctx).apply { setEGLContextClientVersion(3); setRenderer(object : GLSurfaceView.Renderer {
            override fun onSurfaceCreated(g: javax.microedition.khronos.opengles.GL10?, c: javax.microedition.khronos.egl.EGLConfig?) {}
            override fun onSurfaceChanged(g: javax.microedition.khronos.opengles.GL10?, w: Int, h: Int) { android.opengl.GLES30.glViewport(0,0,w,h) }
            override fun onDrawFrame(g: javax.microedition.khronos.opengles.GL10?) { android.opengl.GLES30.glClearColor(0.8f,0.2f,0.2f,1f); android.opengl.GLES30.glClear(android.opengl.GLES30.GL_COLOR_BUFFER_BIT) }
        }) } })
    }
}
EOF

cat > core-engine/build.gradle.kts << 'EOF'
plugins { id("com.android.library"); id("org.jetbrains.kotlin.android") }
android {
    namespace = "com.chromaforge.engine"
    compileSdk = 35
    defaultConfig { minSdk = 26; externalNativeBuild { cmake { cppFlags += "-std=c++17" } } }
    externalNativeBuild { cmake { path = file("src/main/cpp/CMakeLists.txt"); version = "3.22.1" } }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    kotlinOptions { jvmTarget = "17" }
}
EOF

cat > core-engine/src/main/cpp/CMakeLists.txt << 'EOF'
cmake_minimum_required(VERSION 3.22.1)
project(chromaforge_engine CXX)
set(CMAKE_CXX_STANDARD 17)
add_library(chromaforge_engine SHARED engine/EngineApi.cpp jni/jni_bridge.cpp)
target_include_directories(chromaforge_engine PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/engine)
target_link_libraries(chromaforge_engine PRIVATE android log)
EOF

cat > core-engine/src/main/cpp/engine/EngineApi.h << 'EOF'
#pragma once
#include <string>
namespace chromaforge { class EngineApi { public: static std::string getVersion(); }; }
EOF

cat > core-engine/src/main/cpp/engine/EngineApi.cpp << 'EOF'
#include "EngineApi.h"
namespace chromaforge { std::string EngineApi::getVersion() { return "ChromaForge Engine 0.1.0-phase0"; } }
EOF

cat > core-engine/src/main/cpp/jni/jni_bridge.cpp << 'EOF'
#include <jni.h>
#include "EngineApi.h"
extern "C" JNIEXPORT jstring JNICALL Java_com_chromaforge_engine_NativeEngine_getVersion(JNIEnv* env, jobject) {
    return env->NewStringUTF(chromaforge::EngineApi::getVersion().c_str());
}
EOF

cat > core-engine/src/main/kotlin/com/chromaforge/engine/NativeEngine.kt << 'EOF'
package com.chromaforge.engine
internal object NativeEngine { init { System.loadLibrary("chromaforge_engine") }; external fun getVersion(): String }
EOF

cat > core-engine/src/main/kotlin/com/chromaforge/engine/EngineApi.kt << 'EOF'
package com.chromaforge.engine
object EngineApi { fun getEngineVersion(): String = NativeEngine.getVersion() }
EOF

echo "Phase 0 files created successfully"

