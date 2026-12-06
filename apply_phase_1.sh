#!/usr/bin/env bash
set -e

mkdir -p core-engine/src/main/cpp/render

cat > core-engine/src/main/cpp/render/DeviceCapabilities.h << 'INNER_EOF'
#pragma once
#include <string>
#include <vector>

namespace chromaforge {
struct DeviceCapabilities {
    std::string vendor;
    std::string renderer;
    std::string version;
    std::string glslVersion;
    int maxTextureSize = 0;
    int max3DTextureSize = 0;
    bool supportsRGBA16F = false;
};
DeviceCapabilities queryCapabilities();
}
INNER_EOF

cat > core-engine/src/main/cpp/render/DeviceCapabilities.cpp << 'INNER_EOF'
#include "DeviceCapabilities.h"
#include "gl_util.h"
#include <sstream>

namespace chromaforge {
DeviceCapabilities queryCapabilities() {
    DeviceCapabilities caps;
    const char* v = reinterpret_cast<const char*>(glGetString(GL_VENDOR));
    const char* r = reinterpret_cast<const char*>(glGetString(GL_RENDERER));
    const char* ver = reinterpret_cast<const char*>(glGetString(GL_VERSION));
    const char* glsl = reinterpret_cast<const char*>(glGetString(GL_SHADING_LANGUAGE_VERSION));
    
    caps.vendor = v ? v : "Unknown";
    caps.renderer = r ? r : "Unknown";
    caps.version = ver ? ver : "Unknown";
    caps.glslVersion = glsl ? glsl : "Unknown";
    
    glGetIntegerv(GL_MAX_TEXTURE_SIZE, &caps.maxTextureSize);
    glGetIntegerv(GL_MAX_3D_TEXTURE_SIZE, &caps.max3DTextureSize);

    const char* extStr = reinterpret_cast<const char*>(glGetString(GL_EXTENSIONS));
    if (extStr) {
        std::stringstream ss(extStr);
        std::string ext;
        while (ss >> ext) {
            if (ext == "GL_EXT_color_buffer_half_float" || ext == "GL_EXT_color_buffer_float") {
                caps.supportsRGBA16F = true;
            }
        }
    }
    if (caps.version.find("OpenGL ES 3.2") != std::string::npos) {
        caps.supportsRGBA16F = true;
    }
    return caps;
}
}
INNER_EOF

cat > core-engine/src/main/cpp/render/FloatPipeline.h << 'INNER_EOF'
#pragma once
#include <GLES3/gl3.h>

namespace chromaforge {
class FloatPipeline {
public:
    FloatPipeline();
    ~FloatPipeline();
    bool initialize();
    void resize(int width, int height);
    void render();
    void shutdown();

private:
    GLuint program_ = 0;
    GLuint vao_ = 0;
    GLuint fbo_ = 0;
    GLuint texture_ = 0;
    int    width_ = 0;
    int    height_ = 0;
};
}
INNER_EOF

cat > core-engine/src/main/cpp/render/FloatPipeline.cpp << 'INNER_EOF'
#include "FloatPipeline.h"
#include "gl_util.h"

namespace chromaforge {
namespace {
const char* kVertexShader = R"GLSL(
#version 300 es
out vec2 vUV;
void main() {
    vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
    vUV = p;
    gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
}
)GLSL";

const char* kFragmentShader = R"GLSL(
#version 300 es
precision highp float;
in vec2 vUV;
out vec4 fragColor;
void main() {
    float r = vUV.x;
    float g = vUV.y;
    float b = 0.5 + 0.5 * sin(vUV.x * 10.0);
    fragColor = vec4(r, g, b, 1.0);
}
)GLSL";
}

FloatPipeline::FloatPipeline() = default;
FloatPipeline::~FloatPipeline() { shutdown(); }

bool FloatPipeline::initialize() {
    GLuint vs = compileShader(GL_VERTEX_SHADER, kVertexShader);
    GLuint fs = compileShader(GL_FRAGMENT_SHADER, kFragmentShader);
    if (!vs || !fs) return false;
    program_ = linkProgram(vs, fs);
    glDeleteShader(vs); glDeleteShader(fs);
    if (!program_) return false;

    glGenVertexArrays(1, &vao_);
    glGenFramebuffers(1, &fbo_);
    glGenTextures(1, &texture_);
    return true;
}

void FloatPipeline::resize(int w, int h) {
    if (w == width_ && h == height_) return;
    width_ = w;
    height_ = h;
    
    glBindTexture(GL_TEXTURE_2D, texture_);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA16F, w, h, 0, GL_RGBA, GL_HALF_FLOAT, nullptr);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    
    glBindFramebuffer(GL_FRAMEBUFFER, fbo_);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture_, 0);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
}

void FloatPipeline::render() {
    if (!program_ || !vao_) return;

    glBindFramebuffer(GL_FRAMEBUFFER, fbo_);
    glViewport(0, 0, width_, height_);
    glUseProgram(program_);
    glBindVertexArray(vao_);
    glDrawArrays(GL_TRIANGLES, 0, 3);
    
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glViewport(0, 0, width_, height_);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, fbo_);
    glBindFramebuffer(GL_DRAW_FRAMEBUFFER, 0);
    glBlitFramebuffer(0, 0, width_, height_, 0, 0, width_, height_, GL_COLOR_BUFFER_BIT, GL_NEAREST);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
}

void FloatPipeline::shutdown() {
    if (fbo_) glDeleteFramebuffers(1, &fbo_);
    if (texture_) glDeleteTextures(1, &texture_);
    if (program_) glDeleteProgram(program_);
    if (vao_) glDeleteVertexArrays(1, &vao_);
}
}
INNER_EOF

cat > core-engine/src/main/cpp/render/GradientRenderer.h << 'INNER_EOF'
#pragma once
#include <GLES3/gl3.h>
#include <string>
#include "DeviceCapabilities.h"
#include "FloatPipeline.h"

namespace chromaforge {
class GradientRenderer {
public:
    GradientRenderer();
    ~GradientRenderer();
    GradientRenderer(const GradientRenderer&) = delete;
    GradientRenderer& operator=(const GradientRenderer&) = delete;

    bool initialize();
    void resize(int width, int height);
    void render();
    void shutdown();
    std::string getCapabilities() const;

private:
    GLuint program_ = 0;
    GLuint vao_ = 0;
    GLint  uTime_ = -1;
    DeviceCapabilities caps_;
    FloatPipeline floatPipeline_;
};
}
INNER_EOF

cat > core-engine/src/main/cpp/render/GradientRenderer.cpp << 'INNER_EOF'
#include "GradientRenderer.h"
#include "gl_util.h"
#include <chrono>

namespace chromaforge {
namespace {
const char* kVertexShader = R"GLSL(
#version 300 es
out vec2 vUV;
void main() {
    vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
    vUV = p;
    gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
}
)GLSL";
const char* kFragmentShader = R"GLSL(
#version 300 es
precision highp float;
in vec2 vUV;
out vec4 fragColor;
uniform float uTime;
void main() {
    vec3 col = vec3(vUV.x);
    col += 0.015 * sin(uTime * 2.0 + vUV.x * 12.0);
    fragColor = vec4(col, 1.0);
}
)GLSL";
}

GradientRenderer::GradientRenderer() = default;
GradientRenderer::~GradientRenderer() { shutdown(); }

bool GradientRenderer::initialize() {
    caps_ = queryCapabilities();
    bool okPipeline = floatPipeline_.initialize();
    if (!okPipeline) return false;

    GLuint vs = compileShader(GL_VERTEX_SHADER, kVertexShader);
    GLuint fs = compileShader(GL_FRAGMENT_SHADER, kFragmentShader);
    if (!vs || !fs) return false;
    program_ = linkProgram(vs, fs);
    glDeleteShader(vs); glDeleteShader(fs);
    if (!program_) return false;

    uTime_ = glGetUniformLocation(program_, "uTime");
    glGenVertexArrays(1, &vao_);
    return true;
}

void GradientRenderer::resize(int w, int h) {
    glViewport(0, 0, w, h);
    floatPipeline_.resize(w, h);
}

void GradientRenderer::render() {
    floatPipeline_.render();
}

void GradientRenderer::shutdown() {
    floatPipeline_.shutdown();
    if (program_ != 0) { glDeleteProgram(program_); program_ = 0; }
    if (vao_ != 0) { glDeleteVertexArrays(1, &vao_); vao_ = 0; }
}

std::string GradientRenderer::getCapabilities() const {
    std::string res = "Vendor: " + caps_.vendor + "\n";
    res += "Renderer: " + caps_.renderer + "\n";
    res += "Version: " + caps_.version + "\n";
    res += "Max Tex: " + std::to_string(caps_.maxTextureSize) + "\n";
    res += "RGBA16F: " + std::string(caps_.supportsRGBA16F ? "YES" : "NO");
    return res;
}
}
INNER_EOF

cat > core-engine/src/main/cpp/CMakeLists.txt << 'INNER_EOF'
cmake_minimum_required(VERSION 3.22.1)
project(chromaforge_engine CXX)
set(CMAKE_CXX_STANDARD 17)
add_library(chromaforge_engine SHARED 
    engine/EngineApi.cpp 
    render/DeviceCapabilities.cpp
    render/FloatPipeline.cpp
    render/GradientRenderer.cpp 
    jni/jni_bridge.cpp 
    jni/jni_gl_bridge.cpp
)
target_include_directories(chromaforge_engine PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/engine ${CMAKE_CURRENT_SOURCE_DIR}/render)
target_link_libraries(chromaforge_engine PRIVATE android log GLESv3 EGL)
INNER_EOF

cat > core-engine/src/main/cpp/jni/jni_gl_bridge.cpp << 'INNER_EOF'
#include <jni.h>
#include "GradientRenderer.h"

extern "C" JNIEXPORT jlong JNICALL
Java_com_chromaforge_engine_NativeGradient_create(JNIEnv*, jobject) {
    auto* r = new chromaforge::GradientRenderer();
    if (!r->initialize()) { delete r; return 0; }
    return reinterpret_cast<jlong>(r);
}
extern "C" JNIEXPORT void JNICALL
Java_com_chromaforge_engine_NativeGradient_destroy(JNIEnv*, jobject, jlong handle) {
    delete reinterpret_cast<chromaforge::GradientRenderer*>(handle);
}
extern "C" JNIEXPORT void JNICALL
Java_com_chromaforge_engine_NativeGradient_resize(JNIEnv*, jobject, jlong handle, jint w, jint h) {
    auto* r = reinterpret_cast<chromaforge::GradientRenderer*>(handle);
    if (r) r->resize((int)w, (int)h);
}
extern "C" JNIEXPORT void JNICALL
Java_com_chromaforge_engine_NativeGradient_render(JNIEnv*, jobject, jlong handle) {
    auto* r = reinterpret_cast<chromaforge::GradientRenderer*>(handle);
    if (r) r->render();
}
extern "C" JNIEXPORT jstring JNICALL
Java_com_chromaforge_engine_NativeGradient_getCapabilities(JNIEnv* env, jobject, jlong handle) {
    auto* r = reinterpret_cast<chromaforge::GradientRenderer*>(handle);
    if (!r) return env->NewStringUTF("No renderer");
    return env->NewStringUTF(r->getCapabilities().c_str());
}
INNER_EOF

cat > core-engine/src/main/kotlin/com/chromaforge/engine/NativeGradient.kt << 'INNER_EOF'
package com.chromaforge.engine
object NativeGradient {
    init { System.loadLibrary("chromaforge_engine") }
    external fun create(): Long
    external fun destroy(handle: Long)
    external fun resize(handle: Long, width: Int, height: Int)
    external fun render(handle: Long)
    external fun getCapabilities(handle: Long): String
}
INNER_EOF

cat > app/src/main/kotlin/com/chromaforge/app/MainActivity.kt << 'INNER_EOF'
package com.chromaforge.app

import android.os.Bundle
import android.opengl.GLSurfaceView
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import com.chromaforge.engine.EngineApi
import com.chromaforge.engine.NativeGradient
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { Content() }
    }
}

@Composable
fun Content() {
    var capsText by remember { mutableStateOf("Querying GPU...") }

    Column(modifier = Modifier.fillMaxSize().padding(16.dp)) {
        Text("ChromaForge Phase 1", fontSize = 20.sp)
        Text(EngineApi.getEngineVersion(), fontSize = 14.sp)
        Spacer(modifier = Modifier.height(8.dp))
        Text(capsText, fontSize = 12.sp)
        Spacer(modifier = Modifier.height(16.dp))
        
        AndroidView(
            modifier = Modifier.fillMaxWidth().weight(1f),
            factory = { ctx ->
                GLSurfaceView(ctx).apply {
                    setEGLContextClientVersion(3)
                    setRenderer(object : GLSurfaceView.Renderer {
                        var handle = 0L
                        override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
                            handle = NativeGradient.create()
                            if (handle != 0L) {
                                val caps = NativeGradient.getCapabilities(handle)
                                runOnUiThread { capsText = caps }
                            }
                        }
                        override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
                            if (handle != 0L) NativeGradient.resize(handle, width, height)
                        }
                        override fun onDrawFrame(gl: GL10?) {
                            if (handle != 0L) NativeGradient.render(handle)
                        }
                    })
                }
            }
        )
    }
}
INNER_EOF

git add .
git commit -m "Phase 1: Float pipeline (RGBA16F) and Device Capabilities"
git push
