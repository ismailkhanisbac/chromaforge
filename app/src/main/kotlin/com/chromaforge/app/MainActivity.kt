package com.chromaforge.app

import android.os.Bundle
import android.opengl.GLES30
import android.opengl.GLSurfaceView
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.chromaforge.engine.EngineApi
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
    Column(modifier = Modifier.fillMaxSize().padding(16.dp)) {
        Text("ChromaForge Phase 0")
        Text(EngineApi.getEngineVersion())
        
        AndroidView(
            modifier = Modifier.fillMaxWidth().height(400.dp),
            factory = { ctx ->
                GLSurfaceView(ctx).apply {
                    setEGLContextClientVersion(3)
                    setRenderer(object : GLSurfaceView.Renderer {
                        override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {}
                        override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
                            GLES30.glViewport(0, 0, width, height)
                        }
                        override fun onDrawFrame(gl: GL10?) {
                            GLES30.glClearColor(0.8f, 0.2f, 0.2f, 1f)
                            GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
                        }
                    })
                }
            }
        )
    }
}
