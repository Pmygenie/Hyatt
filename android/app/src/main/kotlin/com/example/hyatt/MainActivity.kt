package com.example.hyatt

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.ContentValues
import android.provider.MediaStore
import android.os.Environment
import android.content.Context
import android.util.Log
import android.os.Build  // Add this if not present

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.hyatt/media_store"
    private val TAG = "MediaStoreSaver"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "saveToDownloads") {
                val bytes = call.argument<ByteArray>("bytes")
                val fileName = call.argument<String>("fileName")
                val mimeType = call.argument<String>("mimeType")

                if (bytes != null && fileName != null && mimeType != null) {
                    try {
                        val uri = saveFileToDownloads(context, bytes, fileName, mimeType)
                        if (uri == null) {
                            throw Exception("Failed to insert file into MediaStore")
                        }
                        result.success(uri.toString())
                    } catch (e: Exception) {
                        Log.e(TAG, "Save error: ${e.message}", e)
                        result.error("SAVE_ERROR", e.message, null)
                    }
                } else {
                    result.error("INVALID_ARGS", "Missing arguments", null)
                }
            } else if (call.method == "openFile") {
                val uriString = call.argument<String>("uri")
                if (uriString != null) {
                    try {
                        val uri = android.net.Uri.parse(uriString)
                        val intent = android.content.Intent(android.content.Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
                            addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        context.startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        Log.e(TAG, "Open error: ${e.message}", e)
                        result.error("OPEN_ERROR", e.message, null)
                    }
                } else {
                    result.error("INVALID_ARGS", "Missing URI", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun saveFileToDownloads(
        context: Context,
        bytes: ByteArray,
        fileName: String,
        mimeType: String
    ): android.net.Uri? {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
        }

        val resolver = context.contentResolver
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)

        if (uri != null) {
            try {
                resolver.openOutputStream(uri)?.use { outputStream ->
                    outputStream.write(bytes)
                    outputStream.flush()
                    Log.d(TAG, "Wrote ${bytes.size} bytes to URI: $uri")
                } ?: run {
                    Log.e(TAG, "Failed to open output stream for URI: $uri")
                    resolver.delete(uri, null, null)
                    return null
                }

                // Release pending status
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    values.clear()
                    values.put(MediaStore.MediaColumns.IS_PENDING, 0)
                    resolver.update(uri, values, null, null)
                }
            } catch (e: Exception) {
                Log.e(TAG, "Write failed: ${e.message}", e)
                resolver.delete(uri, null, null)
                return null
            }
        } else {
            Log.e(TAG, "Failed to insert URI")
        }

        return uri
    }
}