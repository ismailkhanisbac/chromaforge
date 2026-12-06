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
