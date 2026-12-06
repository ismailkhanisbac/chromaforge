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
