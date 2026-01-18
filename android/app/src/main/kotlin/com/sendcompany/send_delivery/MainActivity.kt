package com.sendcompany.send_delivery

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import androidx.multidex.MultiDex
import android.content.Context

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        try {
            super.onCreate(savedInstanceState)
        } catch (e: Exception) {
            // Log the error for debugging
            android.util.Log.e("MainActivity", "Error in onCreate", e)
        }
    }
    
    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        MultiDex.install(this)
    }
}
