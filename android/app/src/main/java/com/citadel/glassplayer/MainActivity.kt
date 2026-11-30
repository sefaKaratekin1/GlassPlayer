package com.citadel.glassplayer

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.citadel.glassplayer.manager.*
import com.citadel.glassplayer.model.AudioTrack
import com.citadel.glassplayer.ui.components.LiquidBackground
import com.citadel.glassplayer.ui.components.liquidGlass
import com.citadel.glassplayer.ui.components.liquidGlassCircle

class MainActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Android 13+ Bildirim izni
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 101)
            }
        }

        val audioManager = AudioManager.getInstance(this)
        val authManager = AuthManager.getInstance(this)
        val playlistManager = PlaylistManager.getInstance(this)
        val chatManager = ChatManager.getInstance(this)
        val downloadManager = YouTubeDownloadManager.getInstance(this)

        setContent {
            MaterialTheme(colorScheme = darkColorScheme()) {
                Surface(modifier = Modifier.fillMaxSize(), color = Color.Black) {
                    MainScreen(
                        audioManager = audioManager,
                        authManager = authManager,
                        playlistManager = playlistManager,
                        chatManager = chatManager,
                        downloadManager = downloadManager
                    )
                }
            }
        }
    }
}

enum class ActiveSheet {
    NONE, TRACK_LIST, PLAYLISTS, ADD_TRACK, CHAT, PROFILE
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MainScreen(
    audioManager: AudioManager,
    authManager: AuthManager,
    playlistManager: PlaylistManager,
    chatManager: ChatManager,
    downloadManager: YouTubeDownloadManager
) {
    val haptic = LocalHapticFeedback.current
    var activeSheet by remember { mutableStateOf(ActiveSheet.NONE) }

    val currentTrack by audioManager.currentTrack.collectAsState()
    val isPlaying by audioManager.isPlaying.collectAsState()
    val currentTimeMs by audioManager.currentTimeMs.collectAsState()
    val durationMs by audioManager.durationMs.collectAsState()
    val playbackMode by audioManager.playbackMode.collectAsState()
    val folderName by audioManager.selectedFolderName.collectAsState()
    val currentUser by authManager.currentUser.collectAsState()

    // SAF Klasör Seçici Launcher
    val folderPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocumentTree()
    ) { uri: Uri? ->
        if (uri != null) {
            audioManager.setFolderUri(uri)
        }
    }

    Box(modifier = Modifier.fillMaxSize()) {
        LiquidBackground()

        Column(
            modifier = Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .navigationBarsPadding()
                .padding(horizontal = 20.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            // MARK: - Üst Bar (Klasör, Sohbet, İndir, Listeler, Profil)
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 10.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                // Klasör Seç Butonu
                Row(
                    modifier = Modifier
                        .liquidGlass(shape = RoundedCornerShape(16.dp))
                        .clickable {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            folderPickerLauncher.launch(null)
                        }
                        .padding(horizontal = 12.dp, vertical = 8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(Icons.Default.Folder, contentDescription = "Klasör", tint = Color(0xFF06B6D4), modifier = Modifier.size(16.dp))
                    Text(
                        text = folderName,
                        color = Color.White,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.widthIn(max = 90.dp)
                    )
                }

                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    // Sohbet Butonu
                    IconButton(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            activeSheet = ActiveSheet.CHAT
                        },
                        modifier = Modifier.size(40.dp).liquidGlassCircle()
                    ) {
                        Icon(Icons.Default.ChatBubble, contentDescription = "Sohbet", tint = Color.White, modifier = Modifier.size(18.dp))
                    }

                    // İndir Butonu
                    Row(
                        modifier = Modifier
                            .height(40.dp)
                            .liquidGlass(shape = RoundedCornerShape(14.dp))
                            .clickable {
                                haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                activeSheet = ActiveSheet.ADD_TRACK
                            }
                            .padding(horizontal = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Icon(Icons.Default.Download, contentDescription = "İndir", tint = Color(0xFF06B6D4), modifier = Modifier.size(16.dp))
                        Text("İndir", color = Color.White, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    }

                    // Çalma Listeleri
                    IconButton(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            activeSheet = ActiveSheet.PLAYLISTS
                        },
                        modifier = Modifier.size(40.dp).liquidGlassCircle()
                    ) {
                        Icon(Icons.Default.QueueMusic, contentDescription = "Listeler", tint = Color.White, modifier = Modifier.size(18.dp))
                    }

                    // Profil Butonu
                    Box(
                        modifier = Modifier
                            .size(40.dp)
                            .liquidGlassCircle()
                            .clickable {
                                haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                activeSheet = ActiveSheet.PROFILE
                            },
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = currentUser.displayName.take(1).uppercase(),
                            color = Color.White,
                            fontWeight = FontWeight.Bold,
                            fontSize = 15.sp
                        )
                    }

                    // Şarkı Listesi
                    IconButton(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            activeSheet = ActiveSheet.TRACK_LIST
                        },
                        modifier = Modifier.size(40.dp).liquidGlassCircle()
                    ) {
                        Icon(Icons.Default.FormatListBulleted, contentDescription = "Şarkılar", tint = Color.White, modifier = Modifier.size(18.dp))
                    }
                }
            }

            Spacer(modifier = Modifier.height(10.dp))

            // MARK: - Albüm Kapağı / Liquid Glass Gösterge
            Box(
                modifier = Modifier
                    .size(230.dp)
                    .liquidGlass(shape = RoundedCornerShape(32.dp)),
                contentAlignment = Alignment.Center
            ) {
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(
                        imageVector = if (isPlaying) Icons.Default.GraphicEq else Icons.Default.MusicNote,
                        contentDescription = "Playing",
                        tint = Color(0xFF06B6D4),
                        modifier = Modifier.size(64.dp)
                    )
                    Text(
                        text = "LIQUID GLASS",
                        color = Color.White.copy(alpha = 0.5f),
                        fontSize = 11.sp,
                        fontWeight = FontWeight.SemiBold,
                        letterSpacing = 2.sp
                    )
                }
            }

            Spacer(modifier = Modifier.height(10.dp))

            // MARK: - Şarkı Başlığı ve Sanatçı
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    text = currentTrack?.title ?: "Müzik Seçilmedi",
                    color = Color.White,
                    fontSize = 20.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                Text(
                    text = currentTrack?.artist ?: "Klasör seçin veya linkle indirin",
                    color = Color.White.copy(alpha = 0.65f),
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Medium,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }

            // MARK: - Çalma Modları Barı (Listeden Çal, Karıştır, 1 Tekrarla)
            Row(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier.padding(vertical = 8.dp)
            ) {
                PlaybackMode.values().forEach { mode ->
                    val isSelected = playbackMode == mode
                    Box(
                        modifier = Modifier
                            .height(34.dp)
                            .liquidGlass(
                                shape = RoundedCornerShape(12.dp),
                                backgroundColor = if (isSelected) Color(0x5506B6D4) else Color.White.copy(alpha = 0.05f),
                                borderColor = if (isSelected) Color(0xFF06B6D4) else Color.White.copy(alpha = 0.1f)
                            )
                            .clickable {
                                haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                audioManager.setPlaybackMode(mode)
                            }
                            .padding(horizontal = 10.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = mode.title,
                            color = if (isSelected) Color.White else Color.White.copy(alpha = 0.6f),
                            fontSize = 11.sp,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                        )
                    }
                }
            }

            // MARK: - İlerleme Çubuğu (Scrubber)
            Column(modifier = Modifier.fillMaxWidth().padding(horizontal = 8.dp)) {
                val progress = if (durationMs > 0) currentTimeMs.toFloat() / durationMs.toFloat() else 0f
                Slider(
                    value = progress.coerceIn(0f, 1f),
                    onValueChange = { newProg ->
                        val target = (newProg * durationMs).toLong()
                        audioManager.seekTo(target)
                    },
                    colors = SliderDefaults.colors(
                        thumbColor = Color(0xFF06B6D4),
                        activeTrackColor = Color(0xFF06B6D4),
                        inactiveTrackColor = Color.White.copy(alpha = 0.2f)
                    )
                )

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(formatTime(currentTimeMs), color = Color.White.copy(alpha = 0.5f), fontSize = 11.sp)
                    Text(formatTime(durationMs), color = Color.White.copy(alpha = 0.5f), fontSize = 11.sp)
                }
            }

            // MARK: - Oynatıcı Kontrolleri (Glass Panel)
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .liquidGlass(shape = RoundedCornerShape(32.dp))
                    .padding(vertical = 12.dp, horizontal = 20.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Mod Değiştir
                IconButton(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        audioManager.cyclePlaybackMode()
                    },
                    modifier = Modifier.size(44.dp).liquidGlassCircle()
                ) {
                    val icon = when (playbackMode) {
                        PlaybackMode.SEQUENTIAL -> Icons.Default.Repeat
                        PlaybackMode.SHUFFLE -> Icons.Default.Shuffle
                        PlaybackMode.REPEAT_ONE -> Icons.Default.RepeatOne
                    }
                    Icon(icon, contentDescription = "Mod", tint = Color(0xFF06B6D4), modifier = Modifier.size(20.dp))
                }

                // Geri
                IconButton(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        audioManager.previousTrack()
                    },
                    modifier = Modifier.size(50.dp).liquidGlassCircle()
                ) {
                    Icon(Icons.Default.SkipPrevious, contentDescription = "Önceki", tint = Color.White, modifier = Modifier.size(28.dp))
                }

                // Büyük Çal / Duraklat Düğmesi
                Box(
                    modifier = Modifier
                        .size(68.dp)
                        .liquidGlassCircle()
                        .clickable {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            audioManager.togglePlayPause()
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = if (isPlaying) Icons.Default.Pause else Icons.Default.PlayArrow,
                        contentDescription = "Oynat/Durdur",
                        tint = Color(0xFF06B6D4),
                        modifier = Modifier.size(36.dp)
                    )
                }

                // İleri
                IconButton(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        audioManager.nextTrack()
                    },
                    modifier = Modifier.size(50.dp).liquidGlassCircle()
                ) {
                    Icon(Icons.Default.SkipNext, contentDescription = "Sonraki", tint = Color.White, modifier = Modifier.size(28.dp))
                }

                // Kalp / Listeye Ekle
                IconButton(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        activeSheet = ActiveSheet.PLAYLISTS
                    },
                    modifier = Modifier.size(44.dp).liquidGlassCircle()
                ) {
                    Icon(Icons.Default.Favorite, contentDescription = "Favori", tint = Color(0xFFEC4899), modifier = Modifier.size(20.dp))
                }
            }

            Spacer(modifier = Modifier.height(10.dp))
        }

        // Sheet Gösterimleri
        when (activeSheet) {
            ActiveSheet.TRACK_LIST -> {
                TrackListSheet(audioManager = audioManager, onDismiss = { activeSheet = ActiveSheet.NONE })
            }
            ActiveSheet.PLAYLISTS -> {
                PlaylistsSheet(playlistManager = playlistManager, audioManager = audioManager, onDismiss = { activeSheet = ActiveSheet.NONE })
            }
            ActiveSheet.ADD_TRACK -> {
                AddTrackSheet(downloadManager = downloadManager, onDismiss = { activeSheet = ActiveSheet.NONE })
            }
            ActiveSheet.CHAT -> {
                ChatSheet(chatManager = chatManager, authManager = authManager, onDismiss = { activeSheet = ActiveSheet.NONE })
            }
            ActiveSheet.PROFILE -> {
                ProfileSheet(authManager = authManager, onDismiss = { activeSheet = ActiveSheet.NONE })
            }
            ActiveSheet.NONE -> {}
        }
    }
}

fun formatTime(ms: Long): String {
    val totalSeconds = ms / 1000
    val minutes = totalSeconds / 60
    val seconds = totalSeconds % 60
    return "%02d:%02d".format(minutes, seconds)
}
