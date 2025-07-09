package com.example.wallpaper_app

import android.app.WallpaperManager
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.exifinterface.media.ExifInterface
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
                "openBatteryOptimizationSettings" -> {
                    openBatteryOptimizationSettings()
                    result.success(true)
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
            // First, decode the image normally
            val originalBitmap = BitmapFactory.decodeFile(imagePath) ?: return null
            
            // Check if file exists and read EXIF data
            val file = File(imagePath)
            if (!file.exists()) {
                return originalBitmap
            }
            
            // Read EXIF orientation
            val exif = ExifInterface(imagePath)
            val orientation = exif.getAttributeInt(
                ExifInterface.TAG_ORIENTATION, 
                ExifInterface.ORIENTATION_NORMAL
            )
            
            // Only apply rotation if the image actually needs it
            // This handles cases where camera apps save rotated images incorrectly
            val rotationAngle = when (orientation) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                else -> 0f
            }
            
            // If no rotation needed, return original bitmap
            if (rotationAngle == 0f) {
                return originalBitmap
            }
            
            // Apply rotation using Matrix
            val matrix = Matrix()
            matrix.postRotate(rotationAngle)
            
            val rotatedBitmap = Bitmap.createBitmap(
                originalBitmap, 0, 0, originalBitmap.width, originalBitmap.height, matrix, true
            )
            
            // Recycle the original bitmap to free memory
            if (rotatedBitmap != originalBitmap) {
                originalBitmap.recycle()
            }
            
            rotatedBitmap
        } catch (e: Exception) {
            e.printStackTrace()
            // Fallback to normal bitmap loading if EXIF processing fails
            BitmapFactory.decodeFile(imagePath)
        }
    }

    private fun openBatteryOptimizationSettings() {
        try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:$packageName")
                }
            } else {
                // For older versions, open general battery settings
                Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS)
            }
            
            startActivity(intent)
        } catch (e: Exception) {
            e.printStackTrace()
            // Fallback to general app settings
            try {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
                startActivity(intent)
            } catch (ex: Exception) {
                ex.printStackTrace()
                // If all else fails, open general settings
                val intent = Intent(Settings.ACTION_SETTINGS)
                startActivity(intent)
            }
        }
    }
}
