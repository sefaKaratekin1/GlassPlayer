package com.citadel.glassplayer.service

import android.content.Context
import android.util.Base64
import com.citadel.glassplayer.model.ChatGroup
import com.citadel.glassplayer.model.ChatMessage
import com.citadel.glassplayer.model.UserProfile
import com.google.gson.Gson
import com.google.gson.JsonArray
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.util.concurrent.TimeUnit

class CloudService private constructor(private val context: Context) {
    companion object {
        @Volatile
        private var instance: CloudService? = null
        fun getInstance(context: Context): CloudService {
            return instance ?: synchronized(this) {
                instance ?: CloudService(context.applicationContext).also { instance = it }
            }
        }
    }

    private val prefs = context.getSharedPreferences("glass_cloud_prefs", Context.MODE_PRIVATE)
    private val client = OkHttpClient.Builder()
        .connectTimeout(10, TimeUnit.SECONDS)
        .readTimeout(15, TimeUnit.SECONDS)
        .build()
    private val gson = Gson()

    private val _serverUrl = MutableStateFlow(
        prefs.getString("server_url", "https://glassplayer-backend.onrender.com") ?: "https://glassplayer-backend.onrender.com"
    )
    val serverUrl = _serverUrl.asStateFlow()

    private val _isOnline = MutableStateFlow(false)
    val isOnline = _isOnline.asStateFlow()

    fun updateServerUrl(url: String) {
        val clean = url.trim().removeSuffix("/")
        _serverUrl.value = clean
        prefs.edit().putString("server_url", clean).apply()
        checkHealth()
    }

    fun checkHealth() {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val req = Request.Builder().url("${_serverUrl.value}/api/health").build()
                val resp = client.newCall(req).execute()
                _isOnline.value = resp.isSuccessful
            } catch (_: Exception) {
                _isOnline.value = false
            }
        }
    }

    // Mesaj Gönder
    fun sendMessage(msg: ChatMessage, onComplete: (Boolean) -> Unit) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val json = gson.toJson(msg)
                val body = json.toRequestBody("application/json".toMediaType())
                val req = Request.Builder().url("${_serverUrl.value}/api/messages").post(body).build()
                val resp = client.newCall(req).execute()
                onComplete(resp.isSuccessful)
            } catch (_: Exception) {
                onComplete(false)
            }
        }
    }

    // Mesajları Çek
    fun fetchMessages(groupId: String? = null, onResult: (List<ChatMessage>) -> Unit) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val url = if (groupId != null) "${_serverUrl.value}/api/messages?groupId=$groupId" else "${_serverUrl.value}/api/messages"
                val req = Request.Builder().url(url).build()
                val resp = client.newCall(req).execute()
                val str = resp.body?.string() ?: ""
                val obj = JsonParser.parseString(str).asJsonObject
                val arr = obj.getAsJsonArray("messages")
                val list = mutableListOf<ChatMessage>()
                for (item in arr) {
                    list.add(gson.fromJson(item, ChatMessage::class.java))
                }
                onResult(list)
            } catch (_: Exception) {
                onResult(emptyList())
            }
        }
    }

    // Grupları Çek
    fun fetchGroups(onResult: (List<ChatGroup>) -> Unit) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val req = Request.Builder().url("${_serverUrl.value}/api/groups").build()
                val resp = client.newCall(req).execute()
                val str = resp.body?.string() ?: ""
                val obj = JsonParser.parseString(str).asJsonObject
                val arr = obj.getAsJsonArray("groups")
                val list = mutableListOf<ChatGroup>()
                for (item in arr) {
                    list.add(gson.fromJson(item, ChatGroup::class.java))
                }
                onResult(list)
            } catch (_: Exception) {
                onResult(emptyList())
            }
        }
    }

    // Grup Oluştur
    fun createGroup(group: ChatGroup, onComplete: (Boolean) -> Unit) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val json = gson.toJson(group)
                val body = json.toRequestBody("application/json".toMediaType())
                val req = Request.Builder().url("${_serverUrl.value}/api/groups").post(body).build()
                val resp = client.newCall(req).execute()
                onComplete(resp.isSuccessful)
            } catch (_: Exception) {
                onComplete(false)
            }
        }
    }

    // GIPHY GIF Arama
    fun searchGiphyGifs(query: String, onResult: (List<String>) -> Unit) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                // Public demo Giphy client
                val key = String(Base64.decode("ZGM2emFUT3hGSm16Qw==", Base64.DEFAULT)).trim()
                val endpoint = if (query.isBlank()) {
                    "https://api.giphy.com/v1/gifs/trending?api_key=$key&limit=20&rating=g"
                } else {
                    "https://api.giphy.com/v1/gifs/search?api_key=$key&q=$query&limit=20&rating=g"
                }
                val req = Request.Builder().url(endpoint).build()
                val resp = client.newCall(req).execute()
                val str = resp.body?.string() ?: ""
                val obj = JsonParser.parseString(str).asJsonObject
                val data = obj.getAsJsonArray("data")
                val urls = mutableListOf<String>()
                for (item in data) {
                    val images = item.asJsonObject.getAsJsonObject("images")
                    val fixedHeight = images.getAsJsonObject("fixed_height") ?: images.getAsJsonObject("original")
                    val url = fixedHeight.get("url").asString
                    urls.add(url)
                }
                onResult(urls)
            } catch (_: Exception) {
                onResult(emptyList())
            }
        }
    }
}
