package com.citadel.glassplayer.manager

import android.content.Context
import android.net.Uri
import android.os.Environment
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.TimeUnit

class YouTubeDownloadManager private constructor(private val context: Context) {
    companion object {
        @Volatile
        private var instance: YouTubeDownloadManager? = null
        fun getInstance(context: Context): YouTubeDownloadManager {
            return instance ?: synchronized(this) {
                instance ?: YouTubeDownloadManager(context.applicationContext).also { instance = it }
            }
        }
    }

    private val client = OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(60, TimeUnit.SECONDS)
        .build()

    private val _isDownloading = MutableStateFlow(false)
    val isDownloading = _isDownloading.asStateFlow()

    private val _statusMessage = MutableStateFlow("")
    val statusMessage = _statusMessage.asStateFlow()

    fun downloadAudio(youtubeUrl: String, onComplete: (Boolean, String?) -> Unit) {
        val trimmed = youtubeUrl.trim()
        if (!trimmed.contains("youtube.com") && !trimmed.contains("youtu.be")) {
            _statusMessage.value = "Geçersiz YouTube linki!"
            onComplete(false, "Geçersiz YouTube linki!")
            return
        }

        _isDownloading.value = true
        _statusMessage.value = "Ses akışı alınıyor..."

        CoroutineScope(Dispatchers.IO).launch {
            try {
                val jsonPayload = JsonObject().apply {
                    addProperty("url", trimmed)
                    addProperty("downloadMode", "audio")
                    addProperty("audioFormat", "mp3")
                    addProperty("audioBitrate", "320")
                }

                val body = jsonPayload.toString().toRequestBody("application/json".toMediaType())
                val request = Request.Builder()
                    .url("https://api.cobalt.tools/")
                    .addHeader("Accept", "application/json")
                    .addHeader("Content-Type", "application/json")
                    .post(body)
                    .build()

                val response = client.newCall(request).execute()
                val responseStr = response.body?.string() ?: ""
                val json = JsonParser.parseString(responseStr).asJsonObject

                val streamUrl = when {
                    json.has("url") -> json.get("url").asString
                    else -> null
                }

                if (streamUrl.isNullOrEmpty()) {
                    withContext(Dispatchers.Main) {
                        _isDownloading.value = false
                        _statusMessage.value = "Ses linki çözülemedi."
                        onComplete(false, "Ses linki çözülemedi.")
                    }
                    return@launch
                }

                withContext(Dispatchers.Main) {
                    _statusMessage.value = "MP3 İndiriliyor..."
                }

                // İndirme işlemi
                val fileRequest = Request.Builder().url(streamUrl).build()
                val fileResponse = client.newCall(fileRequest).execute()
                val inputStream = fileResponse.body?.byteStream()

                val musicDir = context.getExternalFilesDir(Environment.DIRECTORY_MUSIC) ?: context.filesDir
                val filename = "YT_Track_${System.currentTimeMillis()}.mp3"
                val destFile = File(musicDir, filename)

                if (inputStream != null) {
                    FileOutputStream(destFile).use { output ->
                        inputStream.copyTo(output)
                    }

                    withContext(Dispatchers.Main) {
                        _isDownloading.value = false
                        _statusMessage.value = "Başarıyla İndirildi!"
                        val uri = Uri.fromFile(destFile)
                        AudioManager.getInstance(context).addDownloadedTrack(uri, destFile.nameWithoutExtension, "YouTube")
                        onComplete(true, null)
                    }
                } else {
                    withContext(Dispatchers.Main) {
                        _isDownloading.value = false
                        _statusMessage.value = "İndirme akışı boş."
                        onComplete(false, "İndirme akışı boş.")
                    }
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) {
                    _isDownloading.value = false
                    _statusMessage.value = "Hata: ${e.localizedMessage}"
                    onComplete(false, e.localizedMessage)
                }
            }
        }
    }
}
