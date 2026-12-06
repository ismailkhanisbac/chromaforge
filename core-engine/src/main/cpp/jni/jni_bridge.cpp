#include <jni.h>
#include "EngineApi.h"
extern "C" JNIEXPORT jstring JNICALL Java_com_chromaforge_engine_NativeEngine_getVersion(JNIEnv* env, jobject) {
    return env->NewStringUTF(chromaforge::EngineApi::getVersion().c_str());
}
