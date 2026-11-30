package com.citadel.glassplayer.manager

import android.content.Context
import com.citadel.glassplayer.model.Playlist
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow

class PlaylistManager private constructor(private val context: Context) {
    companion object {
        @Volatile
        private var instance: PlaylistManager? = null
        fun getInstance(context: Context): PlaylistManager {
            return instance ?: synchronized(this) {
                instance ?: PlaylistManager(context.applicationContext).also { instance = it }
            }
        }
    }

    private val prefs = context.getSharedPreferences("glass_playlist_prefs", Context.MODE_PRIVATE)
    private val gson = Gson()

    private val _playlists = MutableStateFlow<List<Playlist>>(emptyList())
    val playlists = _playlists.asStateFlow()

    init {
        loadPlaylists()
    }

    fun createPlaylist(name: String, description: String = "") {
        if (name.isBlank()) return
        val pl = Playlist(name = name.trim(), description = description.trim())
        val updated = _playlists.value.toMutableList().apply { add(pl) }
        _playlists.value = updated
        savePlaylists()
    }

    fun deletePlaylist(id: String) {
        val updated = _playlists.value.filter { it.id != id }
        _playlists.value = updated
        savePlaylists()
    }

    fun addTrackToPlaylist(playlistId: String, trackUri: String) {
        val pl = _playlists.value.find { it.id == playlistId } ?: return
        if (!pl.trackUris.contains(trackUri)) {
            pl.trackUris.add(trackUri)
            savePlaylists()
        }
    }

    private fun savePlaylists() {
        prefs.edit().putString("saved_playlists", gson.toJson(_playlists.value)).apply()
    }

    private fun loadPlaylists() {
        val json = prefs.getString("saved_playlists", null)
        if (json != null) {
            try {
                val type = object : TypeToken<List<Playlist>>() {}.type
                _playlists.value = gson.fromJson(json, type)
            } catch (_: Exception) {}
        } else {
            _playlists.value = listOf(Playlist(name = "Favoriler", description = "En sevdiklerim"))
            savePlaylists()
        }
    }
}
