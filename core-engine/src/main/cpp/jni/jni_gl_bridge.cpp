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
