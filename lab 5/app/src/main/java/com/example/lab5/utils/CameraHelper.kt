package com.example.lab5.utils

import android.content.Context
import android.net.Uri
import androidx.core.content.FileProvider
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.io.IOException
import java.util.UUID

object CameraHelper {

    private const val AVATARS_DIR_NAME = "avatars"

    fun getAvatarsDirectory(context: Context): File {
        val dir = File(context.filesDir, AVATARS_DIR_NAME)
        if (!dir.exists()) {
            dir.mkdirs()
        }
        return dir
    }

    fun createAvatarFile(context: Context): Result<File> {
        return runCatching {
            val dir = getAvatarsDirectory(context)
            if (!dir.exists() && !dir.mkdirs()) {
                throw IOException("Unable to create avatars directory")
            }
            val fileName = "avatar_${System.currentTimeMillis()}_${UUID.randomUUID().toString().take(8)}.jpg"
            File(dir, fileName)
        }
    }

    fun getContentUri(context: Context, file: File): Result<Uri> {
        return runCatching {
            FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                file
            )
        }
    }

    suspend fun copyUriToAvatarFile(context: Context, sourceUri: Uri): Result<String> =
        withContext(Dispatchers.IO) {
            runCatching {
                val targetFile = createAvatarFile(context).getOrThrow()
                try {
                    val inputStream = context.contentResolver.openInputStream(sourceUri)
                        ?: throw IOException("Unable to open selected image")
                    inputStream.use { input ->
                        targetFile.outputStream().use { output ->
                            input.copyTo(output)
                        }
                    }
                    if (!targetFile.exists() || targetFile.length() == 0L) {
                        targetFile.delete()
                        throw IOException("Selected image file is empty")
                    }
                    targetFile.absolutePath
                } catch (e: Exception) {
                    if (targetFile.exists()) {
                        targetFile.delete()
                    }
                    throw e
                }
            }
        }

    fun deleteAvatarFile(context: Context, path: String?) {
        if (path.isNullOrBlank()) return
        runCatching {
            val avatarsDir = getAvatarsDirectory(context).canonicalFile
            val target = File(path).canonicalFile
            if (target.path.startsWith(avatarsDir.path + File.separator) && target.exists()) {
                target.delete()
            }
        }
    }

    fun isValidAvatarFile(path: String?): Boolean {
        if (path.isNullOrBlank()) return false
        val file = File(path)
        return file.exists() && file.length() > 0L
    }
}
