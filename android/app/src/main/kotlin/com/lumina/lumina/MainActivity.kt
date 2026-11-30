package com.lumina.lumina

import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Extends AudioServiceActivity (not FlutterActivity) so that
 * just_audio_background can host the media session and keep playback alive
 * with lock-screen / notification controls.
 *
 * It also exposes a small `com.lumina.lumina/files` channel for the two file
 * operations that cannot be done from Dart alone on modern Android:
 *
 *  * `saveToDownloads` — copies a track into the public `Download/Lumina`
 *    folder through MediaStore. Writing there directly needs
 *    `WRITE_EXTERNAL_STORAGE` on API < 29 and is forbidden on API 29+, so the
 *    insert has to go through the content resolver.
 *  * `deleteMedia` — deletes a file the app does not own. On API 30+ a plain
 *    `File.delete()` fails for media owned by another app; MediaStore's
 *    `delete` call is the supported route.
 */
class MainActivity : AudioServiceActivity() {

    private val channelName = "com.lumina.lumina/files"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val path = call.argument<String>("path")
                        val fileName = call.argument<String>("fileName")
                        val mimeType = call.argument<String>("mimeType") ?: "audio/*"
                        if (path == null || fileName == null) {
                            result.error("bad_args", "path and fileName are required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(saveToDownloads(path, fileName, mimeType))
                        } catch (e: Exception) {
                            result.error("save_failed", e.message, null)
                        }
                    }

                    "deleteMedia" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("bad_args", "path is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(deleteMedia(path))
                        } catch (e: Exception) {
                            result.error("delete_failed", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Copies [sourcePath] into `Download/Lumina/[fileName]`.
     *
     * Returns the display path on success, or null when the copy could not be
     * completed. On API 29+ the row is inserted into MediaStore first and the
     * bytes are streamed into the returned URI; on older versions the file is
     * written directly to the public Downloads directory.
     */
    private fun saveToDownloads(sourcePath: String, fileName: String, mimeType: String): String? {
        val source = File(sourcePath)
        if (!source.exists()) return null

        val relativeDir = "${Environment.DIRECTORY_DOWNLOADS}/Lumina"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativeDir)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            val uri: Uri = contentResolver.insert(collection, values) ?: return null

            try {
                contentResolver.openOutputStream(uri)?.use { out ->
                    source.inputStream().use { input -> input.copyTo(out) }
                } ?: return null

                values.clear()
                values.put(MediaStore.MediaColumns.IS_PENDING, 0)
                contentResolver.update(uri, values, null, null)
                return "$relativeDir/$fileName"
            } catch (e: Exception) {
                contentResolver.delete(uri, null, null)
                return null
            }
        }

        // API < 29: write straight into the public folder.
        @Suppress("DEPRECATION")
        val downloads = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val targetDir = File(downloads, "Lumina")
        if (!targetDir.exists() && !targetDir.mkdirs()) return null

        val target = File(targetDir, fileName)
        return try {
            source.inputStream().use { input ->
                target.outputStream().use { out -> input.copyTo(out) }
            }
            "$relativeDir/$fileName"
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Deletes the media file at [path].
     *
     * Tries a direct unlink first (works for files this app owns), then
     * MediaStore (the supported route for files it does not).
     */
    private fun deleteMedia(path: String): Boolean {
        val file = File(path)

        try {
            if (file.exists() && file.delete()) return true
        } catch (_: Exception) {
            // Fall through to MediaStore.
        }

        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            @Suppress("DEPRECATION")
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }

        val selection = "${MediaStore.MediaColumns.DATA} = ?"
        val args = arrayOf(path)

        return try {
            val deleted = contentResolver.delete(collection, selection, args)
            deleted > 0 || !file.exists()
        } catch (e: Exception) {
            !file.exists()
        }
    }
}
