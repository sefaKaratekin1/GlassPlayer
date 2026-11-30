package com.citadel.glassplayer.manager

import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import androidx.documentfile.provider.DocumentFile
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import com.citadel.glassplayer.model.AudioTrack
import com.citadel.glassplayer.model.Playlist
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

enum class PlaybackMode(val title: String) {
    SEQUENTIAL("Listeden Çal"),
    SHUFFLE("Karıştır ve Çal"),
    REPEAT_ONE("Sürekli Tekrarla")
}

class AudioManager private constructor(private val context: Context) {
    companion object {
        @Volatile
        private var instance: AudioManager? = null
        fun getInstance(context: Context): AudioManager {
            return instance ?: synchronized(this) {
                instance ?: AudioManager(context.applicationContext).also { instance = it }
            }
        }
    }

    private val player: ExoPlayer = ExoPlayer.Builder(context)
        .setAudioAttributes(androidx.media3.common.AudioAttributes.DEFAULT, true)
        .setHandleAudioBecomingNoisy(true)
        .build()

    private val _tracks = MutableStateFlow<List<AudioTrack>>(emptyList())
    val tracks = _tracks.asStateFlow()

    private val _currentTrack = MutableStateFlow<AudioTrack?>(null)
    val currentTrack = _currentTrack.asStateFlow()

    private val _isPlaying = MutableStateFlow(false)
    val isPlaying = _isPlaying.asStateFlow()

    private val _currentTimeMs = MutableStateFlow(0L)
    val currentTimeMs = _currentTimeMs.asStateFlow()

    private val _durationMs = MutableStateFlow(0L)
    val durationMs = _durationMs.asStateFlow()

    private val _playbackMode = MutableStateFlow(PlaybackMode.SEQUENTIAL)
    val playbackMode = _playbackMode.asStateFlow()

    private val _selectedFolderName = MutableStateFlow("Müziklerim")
    val selectedFolderName = _selectedFolderName.asStateFlow()

    private val _activePlaylist = MutableStateFlow<Playlist?>(null)
    val activePlaylist = _activePlaylist.asStateFlow()

    private var currentIndex = 0
    private var shuffledIndices = mutableListOf<Int>()

    init {
        player.addListener(object : Player.Listener {
            override fun onIsPlayingChanged(isPlaying: Boolean) {
                _isPlaying.value = isPlaying
            }

            override fun onPlaybackStateChanged(playbackState: Int) {
                if (playbackState == Player.STATE_READY) {
                    _durationMs.value = player.duration.coerceAtLeast(0L)
                } else if (playbackState == Player.STATE_ENDED) {
                    when (_playbackMode.value) {
                        PlaybackMode.REPEAT_ONE -> {
                            player.seekTo(0)
                            player.play()
                        }
                        else -> nextTrack()
                    }
                }
            }
        })

        // Süre güncelleme sayacı
        CoroutineScope(Dispatchers.Main).launch {
            while (true) {
                if (player.isPlaying) {
                    _currentTimeMs.value = player.currentPosition
                }
                kotlinx.coroutines.delay(500)
            }
        }

        restoreSavedFolder()
    }

    fun setFolderUri(uri: Uri) {
        val prefs = context.getSharedPreferences("glass_player_prefs", Context.MODE_PRIVATE)
        prefs.edit().putString("saved_folder_uri", uri.toString()).apply()

        val doc = DocumentFile.fromTreeUri(context, uri)
        _selectedFolderName.value = doc?.name ?: "Seçilen Klasör"
        loadTracksFromTree(uri)
    }

    private fun restoreSavedFolder() {
        val prefs = context.getSharedPreferences("glass_player_prefs", Context.MODE_PRIVATE)
        val uriStr = prefs.getString("saved_folder_uri", null)
        if (uriStr != null) {
            try {
                val uri = Uri.parse(uriStr)
                val doc = DocumentFile.fromTreeUri(context, uri)
                _selectedFolderName.value = doc?.name ?: "Müziklerim"
                loadTracksFromTree(uri)
            } catch (e: Exception) {
                loadLocalMusic()
            }
        } else {
            loadLocalMusic()
        }
    }

    private fun loadTracksFromTree(treeUri: Uri) {
        CoroutineScope(Dispatchers.IO).launch {
            val rootDoc = DocumentFile.fromTreeUri(context, treeUri) ?: return@launch
            val audioFiles = mutableListOf<DocumentFile>()
            scanDirectory(rootDoc, audioFiles)

            val parsedTracks = mutableListOf<AudioTrack>()
            val retriever = MediaMetadataRetriever()

            for (file in audioFiles) {
                try {
                    retriever.setDataSource(context, file.uri)
                    val title = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)
                        ?: file.name?.substringBeforeLast(".") ?: "Bilinmeyen Şarkı"
                    val artist = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)
                        ?: "Bilinmeyen Sanatçı"
                    val durationStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                    val duration = durationStr?.toLongOrNull() ?: 0L

                    parsedTracks.add(AudioTrack(uri = file.uri, title = title, artist = artist, durationMs = duration))
                } catch (e: Exception) {
                    val fallbackTitle = file.name?.substringBeforeLast(".") ?: "Şarkı"
                    parsedTracks.add(AudioTrack(uri = file.uri, title = fallbackTitle, artist = "Bilinmeyen Sanatçı"))
                }
            }

            try { retriever.release() } catch (_: Exception) {}

            withContext(Dispatchers.Main) {
                _tracks.value = parsedTracks
                shuffledIndices = parsedTracks.indices.shuffled().toMutableList()
                if (_currentTrack.value == null && parsedTracks.isNotEmpty()) {
                    prepareTrack(parsedTracks[0], autoPlay = false)
                }
            }
        }
    }

    private fun scanDirectory(dir: DocumentFile, result: MutableList<DocumentFile>) {
        val supportedExts = listOf("mp3", "m4a", "wav", "flac", "aac", "ogg")
        for (file in dir.listFiles()) {
            if (file.isDirectory) {
                scanDirectory(file, result)
            } else if (file.isFile) {
                val ext = file.name?.substringAfterLast(".", "")?.lowercase() ?: ""
                if (supportedExts.contains(ext)) {
                    result.add(file)
                }
            }
        }
    }

    private fun loadLocalMusic() {
        // Cihazdaki varsayılan Müzik dizinini kontrol et
        _selectedFolderName.value = "Yerel Müzikler"
    }

    fun selectTrack(track: AudioTrack) {
        prepareTrack(track, autoPlay = true)
    }

    fun playPlaylist(playlist: Playlist) {
        _activePlaylist.value = playlist
        val playlistTracks = _tracks.value.filter { playlist.trackUris.contains(it.uri.toString()) }
        if (playlistTracks.isNotEmpty()) {
            prepareTrack(playlistTracks[0], autoPlay = true)
        }
    }

    private fun currentList(): List<AudioTrack> {
        val pl = _activePlaylist.value
        return if (pl != null) {
            val filtered = _tracks.value.filter { pl.trackUris.contains(it.uri.toString()) }
            if (filtered.isNotEmpty()) filtered else _tracks.value
        } else {
            _tracks.value
        }
    }

    private fun prepareTrack(track: AudioTrack, autoPlay: Boolean) {
        _currentTrack.value = track
        val list = currentList()
        currentIndex = list.indexOfFirst { it.id == track.id }.coerceAtLeast(0)

        val mediaItem = MediaItem.fromUri(track.uri)
        player.setMediaItem(mediaItem)
        player.prepare()

        _durationMs.value = track.durationMs
        _currentTimeMs.value = 0L

        if (autoPlay) {
            player.play()
        } else {
            player.pause()
        }
    }

    fun togglePlayPause() {
        if (player.isPlaying) {
            player.pause()
        } else {
            if (player.playbackState == Player.STATE_IDLE || player.playbackState == Player.STATE_ENDED) {
                val list = currentList()
                if (list.isNotEmpty()) prepareTrack(list[currentIndex], autoPlay = true)
            } else {
                player.play()
            }
        }
    }

    fun nextTrack() {
        val list = currentList()
        if (list.isEmpty()) return

        if (_playbackMode.value == PlaybackMode.REPEAT_ONE) {
            player.seekTo(0)
            player.play()
            return
        }

        val nextIndex = if (_playbackMode.value == PlaybackMode.SHUFFLE) {
            val currPos = shuffledIndices.indexOf(currentIndex)
            val nxtPos = (currPos + 1) % shuffledIndices.size
            shuffledIndices[nxtPos]
        } else {
            (currentIndex + 1) % list.size
        }

        if (nextIndex in list.indices) {
            prepareTrack(list[nextIndex], autoPlay = true)
        }
    }

    fun previousTrack() {
        val list = currentList()
        if (list.isEmpty()) return

        if (player.currentPosition > 3000) {
            player.seekTo(0)
            return
        }

        val prevIndex = if (_playbackMode.value == PlaybackMode.SHUFFLE) {
            val currPos = shuffledIndices.indexOf(currentIndex)
            val prvPos = if (currPos - 1 < 0) shuffledIndices.size - 1 else currPos - 1
            shuffledIndices[prvPos]
        } else {
            if (currentIndex - 1 < 0) list.size - 1 else currentIndex - 1
        }

        if (prevIndex in list.indices) {
            prepareTrack(list[prevIndex], autoPlay = true)
        }
    }

    fun seekTo(timeMs: Long) {
        player.seekTo(timeMs)
        _currentTimeMs.value = timeMs
    }

    fun setPlaybackMode(mode: PlaybackMode) {
        _playbackMode.value = mode
        if (mode == PlaybackMode.SHUFFLE) {
            shuffledIndices = currentList().indices.shuffled().toMutableList()
        }
    }

    fun cyclePlaybackMode() {
        val next = when (_playbackMode.value) {
            PlaybackMode.SEQUENTIAL -> PlaybackMode.SHUFFLE
            PlaybackMode.SHUFFLE -> PlaybackMode.REPEAT_ONE
            PlaybackMode.REPEAT_ONE -> PlaybackMode.SEQUENTIAL
        }
        setPlaybackMode(next)
    }

    fun addDownloadedTrack(uri: Uri, title: String, artist: String) {
        val newTrack = AudioTrack(uri = uri, title = title, artist = artist)
        val updated = _tracks.value.toMutableList().apply { add(0, newTrack) }
        _tracks.value = updated
        shuffledIndices = updated.indices.shuffled().toMutableList()
    }
}
