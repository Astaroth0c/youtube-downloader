package io.github.astaroth0c.youtube_downloader

import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var insertedUri: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "youtube_downloader/media_store"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveFile" -> saveFile(call, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun saveFile(call: MethodCall, result: MethodChannel.Result) {
        insertedUri = null
        try {
            val sourcePath = call.argument<String>("path")
                ?: throw IllegalArgumentException("path ausente")
            val fileName = call.argument<String>("fileName")
                ?: throw IllegalArgumentException("fileName ausente")
            val isAudio = call.argument<Boolean>("isAudio") ?: false
            val source = File(sourcePath)
            if (!source.exists()) {
                throw IllegalArgumentException("Arquivo de origem inexistente")
            }

            val extension = fileName.substringAfterLast('.', "").lowercase()
            val mimeType = when (extension) {
                "mp4" -> "video/mp4"
                "mkv" -> "video/x-matroska"
                "webm" -> "video/webm"
                "mp3" -> "audio/mpeg"
                "m4a" -> "audio/mp4"
                "vtt" -> "text/vtt"
                "srt" -> "application/x-subrip"
                else -> "application/octet-stream"
            }
            val relativePath =
                if (isAudio) "Music/YoutubeDownloader" else "Movies/YoutubeDownloader"

            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.MediaColumns.RELATIVE_PATH, "$relativePath/")
                }
            }
            val collection = if (isAudio) {
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            } else {
                MediaStore.Video.Media.EXTERNAL_CONTENT_URI
            }

            val uri = contentResolver.insert(collection, values)
                ?: throw IllegalStateException("Falha ao criar entrada no MediaStore")
            insertedUri = uri

            contentResolver.openOutputStream(uri)?.use { output ->
                source.inputStream().use { input -> input.copyTo(output) }
            } ?: throw IllegalStateException("Falha ao abrir stream de saída")

            result.success(uri.toString())
        } catch (e: Exception) {
            insertedUri?.let { contentResolver.delete(it, null, null) }
            insertedUri = null
            result.error("save_file_error", e.message, null)
        }
    }
}
