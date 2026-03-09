package com.example.tracking_app

import android.content.pm.PackageManager
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Verify Google Maps API key is read from manifest (for debugging blank map)
        val appInfo = applicationContext.packageManager.getApplicationInfo(applicationContext.packageName, PackageManager.GET_META_DATA)
        val key = appInfo.metaData?.getString("com.google.android.geo.API_KEY")
        if (key.isNullOrBlank()) {
            Log.e("MapsApiKey", "API key NOT FOUND in manifest. Map tiles will not load.")
        } else {
            val masked = "${key.take(7)}...${key.takeLast(4)}"
            Log.i("MapsApiKey", "API key found: $masked (Maps SDK will use it for tile requests)")
        }
    }
}
