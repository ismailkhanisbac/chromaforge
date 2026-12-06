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
