package com.chromaforge.engine
object NativeGradient {
    init { System.loadLibrary("chromaforge_engine") }
    external fun create(): Long
    external fun destroy(handle: Long)
    external fun resize(handle: Long, width: Int, height: Int)
    external fun render(handle: Long)
    external fun getCapabilities(handle: Long): String
}
