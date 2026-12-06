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
