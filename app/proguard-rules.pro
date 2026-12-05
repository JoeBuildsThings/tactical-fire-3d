# Minimal ProGuard rules for EmberZone: Tactical 3D
-keep class com.emberzone.tactical3d.MainActivity { *; }
-keep class com.emberzone.tactical3d.gfx.** { *; }
-keepclassmembers class * implements android.opengl.GLSurfaceView$Renderer {
    public void onSurfaceCreated(javax.microedition.khronos.opengles.GL10, javax.microedition.khronos.egl.EGLConfig);
    public void onSurfaceChanged(javax.microedition.khronos.opengles.GL10, int, int);
    public void onDrawFrame(javax.microedition.khronos.opengles.GL10);
}
