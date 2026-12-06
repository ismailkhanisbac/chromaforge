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
