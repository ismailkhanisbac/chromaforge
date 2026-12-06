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
