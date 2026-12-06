package com.chromaforge.app
import android.os.Bundle
import android.opengl.GLSurfaceView
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.chromaforge.engine.EngineApi
class MainActivity : ComponentActivity() {
    override fun onCreate(s: Bundle?) { super.onCreate(s); setContent { Content() } }
}
@Composable fun Content() {
    Column(Modifier.fillMaxSize().padding(16.dp)) {
        Text("ChromaForge Phase 0")
        Text(EngineApi.getEngineVersion())
        AndroidView(Modifier.fillMaxWidth().height(400.dp), factory = { ctx -> GLSurfaceView(ctx).apply { setEGLContextClientVersion(3); setRenderer(object : GLSurfaceView.Renderer {
            override fun onSurfaceCreated(g: javax.microedition.khronos.opengles.GL10?, c: javax.microedition.khronos.egl.EGLConfig?) {}
            override fun onSurfaceChanged(g: javax.microedition.khronos.opengles.GL10?, w: Int, h: Int) { android.opengl.GLES30.glViewport(0,0,w,h) }
            override fun onDrawFrame(g: javax.microedition.khronos.opengles.GL10?) { android.opengl.GLES30.glClearColor(0.8f,0.2f,0.2f,1f); android.opengl.GLES30.glClear(android.opengl.GLES30.GL_COLOR_BUFFER_BIT) }
        }) } })
    }
}
