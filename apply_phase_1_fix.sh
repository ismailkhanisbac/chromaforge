#!/usr/bin/env bash
set -e

cat > core-engine/src/main/cpp/render/DeviceCapabilities.h << 'INNER_EOF'
#pragma once
#include <string>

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
#include <cstring>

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

    if (caps.version.find("OpenGL ES 3.2") != std::string::npos || 
        caps.version.find("OpenGL ES 3.1") != std::string::npos) {
        caps.supportsRGBA16F = true;
    }
    
    const char* extStr = reinterpret_cast<const char*>(glGetString(GL_EXTENSIONS));
    if (extStr) {
        if (strstr(extStr, "GL_EXT_color_buffer_half_float") != nullptr ||
            strstr(extStr, "GL_EXT_color_buffer_float") != nullptr) {
            caps.supportsRGBA16F = true;
        }
    }
    return caps;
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
#include <string>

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
    vec3 col = vec3(vUV.x);
    col += 0.015 * sin(vUV.x * 12.0);
    fragColor = vec4(col, 1.0);
}
)GLSL";
}

GradientRenderer::GradientRenderer() = default;
GradientRenderer::~GradientRenderer() { shutdown(); }

bool GradientRenderer::initialize() {
    caps_ = queryCapabilities();
    if (!floatPipeline_.initialize()) return false;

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

cat > core-engine/src/main/cpp/jni/jni_gl_bridge.cpp << 'INNER_EOF'
#include <jni.h>
#include <string>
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
    std::string caps = r->getCapabilities();
    return env->NewStringUTF(caps.c_str());
}
INNER_EOF

git add .
git commit -m "fix: C++ compilation error for NDK"
git push
