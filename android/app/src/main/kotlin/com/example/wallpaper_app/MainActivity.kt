package com.example.wallpaper_app

import android.app.WallpaperManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity: FlutterFragmentActivity() {
    private val CHANNEL = "wallpaper_manager"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setWallpaper" -> {
                    val imagePath = call.argument<String>("imagePath")
                    val isLockScreen = call.argument<Boolean>("isLockScreen") ?: false
                    
                    if (imagePath != null) {
                        val success = setWallpaper(imagePath, isLockScreen)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "Image path is required", null)
                    }
                }
                "setBothWallpapers" -> {
                    val imagePath = call.argument<String>("imagePath")
                    
                    if (imagePath != null) {
                        val success = setBothWallpapers(imagePath)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "Image path is required", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun setWallpaper(imagePath: String, isLockScreen: Boolean): Boolean {
        return try {
            val wallpaperManager = WallpaperManager.getInstance(this)
            val bitmap = loadBitmapWithCorrectOrientation(imagePath)
            
            if (bitmap != null) {
                if (isLockScreen) {
                    wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_LOCK)
                } else {
                    wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_SYSTEM)
                }
                true
            } else {
                false
            }
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun setBothWallpapers(imagePath: String): Boolean {
        return try {
            val wallpaperManager = WallpaperManager.getInstance(this)
            val bitmap = loadBitmapWithCorrectOrientation(imagePath)
            
            if (bitmap != null) {
                wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK)
                true
            } else {
                false
            }
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun loadBitmapWithCorrectOrientation(imagePath: String): Bitmap? {
        return try {
            // Simply decode the image without applying any EXIF rotation
            // The image should already be displayed correctly as the user sees it
            BitmapFactory.decodeFile(imagePath)
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }
}
