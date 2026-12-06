package com.chromaforge.engine
internal object NativeEngine { init { System.loadLibrary("chromaforge_engine") }; external fun getVersion(): String }
