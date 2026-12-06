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
