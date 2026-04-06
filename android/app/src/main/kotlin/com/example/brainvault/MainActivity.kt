package com.example.brainvault

import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val methodChannelName = "brainvault/open_file"
    private val eventChannelName = "brainvault/open_file_events"

    private var pendingFilePath: String? = null
    private var eventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        pendingFilePath = resolveIncomingFilePath(intent)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            methodChannelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialFilePath" -> {
                    result.success(pendingFilePath)
                    pendingFilePath = null
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            eventChannelName
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        val resolvedPath = resolveIncomingFilePath(intent) ?: return
        if (eventSink != null) {
            eventSink?.success(resolvedPath)
        } else {
            pendingFilePath = resolvedPath
        }
    }

    private fun resolveIncomingFilePath(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null

        val uri = intent.data ?: return null
        return when (uri.scheme) {
            "file" -> uri.path
            "content" -> copyContentUriToCache(uri)
            else -> null
        }
    }

    private fun copyContentUriToCache(uri: Uri): String? {
        return try {
            val inputStream = contentResolver.openInputStream(uri) ?: return null
            val extension = contentResolver.getType(uri)
                ?.substringAfterLast('/', "")
                ?.ifBlank { null }
                ?: guessExtensionFromName(queryDisplayName(uri))
                ?: "pdf"
            val fileName = "incoming_${UUID.randomUUID()}.$extension"
            val outputFile = File(cacheDir, fileName)

            inputStream.use { input ->
                FileOutputStream(outputFile).use { output ->
                    input.copyTo(output)
                }
            }

            outputFile.absolutePath
        } catch (_: Exception) {
            null
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        var cursor: Cursor? = null
        return try {
            cursor = contentResolver.query(uri, null, null, null, null)
            if (cursor != null && cursor.moveToFirst()) {
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (nameIndex >= 0) cursor.getString(nameIndex) else null
            } else {
                null
            }
        } finally {
            cursor?.close()
        }
    }

    private fun guessExtensionFromName(fileName: String?): String? {
        if (fileName.isNullOrBlank() || !fileName.contains(".")) return null
        return fileName.substringAfterLast('.').lowercase()
    }
}
