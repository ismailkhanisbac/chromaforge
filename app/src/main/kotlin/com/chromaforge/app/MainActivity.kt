package com.chromaforge.app

import android.os.Bundle
import android.opengl.GLSurfaceView
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import com.chromaforge.engine.EngineApi
import com.chromaforge.engine.NativeGradient
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { Content() }
    }
}

@Composable
fun Content() {
    var capsText by remember { mutableStateOf("Querying GPU...") }

    Column(modifier = Modifier.fillMaxSize().padding(16.dp)) {
        Text("ChromaForge Phase 1", fontSize = 20.sp)
        Text(EngineApi.getEngineVersion(), fontSize = 14.sp)
        Spacer(modifier = Modifier.height(8.dp))
        Text(capsText, fontSize = 12.sp)
        Spacer(modifier = Modifier.height(16.dp))
        
        AndroidView(
            modifier = Modifier.fillMaxWidth().weight(1f),
            factory = { ctx ->
                GLSurfaceView(ctx).apply {
                    setEGLContextClientVersion(3)
                    setRenderer(object : GLSurfaceView.Renderer {
                        var handle = 0L
                        override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
                            handle = NativeGradient.create()
                            if (handle != 0L) {
                                val caps = NativeGradient.getCapabilities(handle)
                                runOnUiThread { capsText = caps }
                            }
                        }
                        override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
                            if (handle != 0L) NativeGradient.resize(handle, width, height)
                        }
                        override fun onDrawFrame(gl: GL10?) {
                            if (handle != 0L) NativeGradient.render(handle)
                        }
                    })
                }
            }
        )
    }
}
