package com.citadel.glassplayer

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.citadel.glassplayer.manager.*
import com.citadel.glassplayer.model.AudioTrack
import com.citadel.glassplayer.service.CloudService
import com.citadel.glassplayer.ui.components.liquidGlass
import com.citadel.glassplayer.ui.components.liquidGlassCircle

// MARK: - Şarkı Listesi Sheet
@Composable
fun TrackListSheet(audioManager: AudioManager, onDismiss: () -> Unit) {
    val tracks by audioManager.tracks.collectAsState()
    val currentTrack by audioManager.currentTrack.collectAsState()
    var search by remember { mutableStateOf("") }

    val filtered = remember(tracks, search) {
        if (search.isBlank()) tracks else tracks.filter {
            it.title.contains(search, ignoreCase = true) || it.artist.contains(search, ignoreCase = true)
        }
    }

    SheetContainer(title = "Çalma Listesi (${tracks.size})", onDismiss = onDismiss) {
        OutlinedTextField(
            value = search,
            onValueChange = { search = it },
            placeholder = { Text("Şarkı veya sanatçı ara...", color = Color.White.copy(alpha = 0.5f)) },
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(16.dp),
            colors = OutlinedTextFieldDefaults.colors(
                focusedTextColor = Color.White,
                unfocusedTextColor = Color.White,
                focusedContainerColor = Color.White.copy(alpha = 0.08f),
                unfocusedContainerColor = Color.White.copy(alpha = 0.05f),
                focusedBorderColor = Color(0xFF06B6D4),
                unfocusedBorderColor = Color.White.copy(alpha = 0.15f),
                cursorColor = Color(0xFF06B6D4)
            ),
            singleLine = true
        )

        Spacer(modifier = Modifier.height(12.dp))

        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.weight(1f)) {
            items(filtered) { track ->
                val isSelected = currentTrack?.id == track.id
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .liquidGlass(
                            shape = RoundedCornerShape(16.dp),
                            backgroundColor = if (isSelected) Color(0x6606B6D4) else Color.White.copy(alpha = 0.06f),
                            borderColor = if (isSelected) Color(0xFF06B6D4) else Color.White.copy(alpha = 0.12f)
                        )
                        .clickable {
                            audioManager.selectTrack(track)
                            onDismiss()
                        }
                        .padding(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    Icon(
                        imageVector = if (isSelected) Icons.Default.VolumeUp else Icons.Default.PlayArrow,
                        contentDescription = null,
                        tint = if (isSelected) Color.White else Color(0xFF06B6D4),
                        modifier = Modifier.size(24.dp)
                    )
                    Column(modifier = Modifier.weight(1f)) {
                        Text(track.title, color = Color.White, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        Text(track.artist, color = Color.White.copy(alpha = 0.6f), fontSize = 12.sp, maxLines = 1)
                    }
                    Text(track.formattedDuration, color = Color.White.copy(alpha = 0.5f), fontSize = 12.sp)
                }
            }
        }
    }
}

// MARK: - Çalma Listeleri Sheet
@Composable
fun PlaylistsSheet(playlistManager: PlaylistManager, audioManager: AudioManager, onDismiss: () -> Unit) {
    val playlists by playlistManager.playlists.collectAsState()
    var showCreateDialog by remember { mutableStateOf(false) }
    var newName by remember { mutableStateOf("") }

    SheetContainer(title = "Çalma Listeleri", onDismiss = onDismiss) {
        Button(
            onClick = { showCreateDialog = true },
            modifier = Modifier.fillMaxWidth().height(48.dp),
            shape = RoundedCornerShape(16.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF06B6D4))
        ) {
            Icon(Icons.Default.Add, contentDescription = null)
            Spacer(modifier = Modifier.width(6.dp))
            Text("Yeni Liste Oluştur", fontWeight = FontWeight.Bold)
        }

        Spacer(modifier = Modifier.height(14.dp))

        LazyColumn(verticalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.weight(1f)) {
            items(playlists) { pl ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .liquidGlass(shape = RoundedCornerShape(16.dp))
                        .padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(pl.name, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("${pl.trackUris.size} Parça", color = Color.White.copy(alpha = 0.6f), fontSize = 12.sp)
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        IconButton(onClick = {
                            audioManager.playPlaylist(pl)
                            onDismiss()
                        }) {
                            Icon(Icons.Default.PlayArrow, contentDescription = "Çal", tint = Color(0xFF06B6D4))
                        }
                        IconButton(onClick = { playlistManager.deletePlaylist(pl.id) }) {
                            Icon(Icons.Default.Delete, contentDescription = "Sil", tint = Color.Red.copy(alpha = 0.7f))
                        }
                    }
                }
            }
        }
    }

    if (showCreateDialog) {
        AlertDialog(
            onDismissRequest = { showCreateDialog = false },
            title = { Text("Yeni Çalma Listesi") },
            text = {
                OutlinedTextField(
                    value = newName,
                    onValueChange = { newName = it },
                    placeholder = { Text("Liste Adı") },
                    shape = RoundedCornerShape(12.dp)
                )
            },
            confirmButton = {
                Button(onClick = {
                    playlistManager.createPlaylist(newName)
                    newName = ""
                    showCreateDialog = false
                }) { Text("Oluştur") }
            },
            dismissButton = {
                TextButton(onClick = { showCreateDialog = false }) { Text("İptal") }
            }
        )
    }
}

// MARK: - Şarkı & Spotify İndir Sheet
@Composable
fun AddTrackSheet(downloadManager: YouTubeDownloadManager, onDismiss: () -> Unit) {
    var urlText by remember { mutableStateOf("") }
    val isDownloading by downloadManager.isDownloading.collectAsState()
    val statusMsg by downloadManager.statusMessage.collectAsState()

    SheetContainer(title = "Şarkı & Liste İndir", onDismiss = onDismiss) {
        Text(
            text = "YouTube veya Spotify linkini yapıştırarak internetsiz dinlemek üzere doğrudan MP3 indirin.",
            color = Color.White.copy(alpha = 0.7f),
            fontSize = 13.sp
        )

        Spacer(modifier = Modifier.height(14.dp))

        OutlinedTextField(
            value = urlText,
            onValueChange = { urlText = it },
            placeholder = { Text("https://youtu.be/... linki yapıştırın", color = Color.White.copy(alpha = 0.4f)) },
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(16.dp),
            colors = OutlinedTextFieldDefaults.colors(
                focusedTextColor = Color.White,
                unfocusedTextColor = Color.White,
                focusedContainerColor = Color.White.copy(alpha = 0.08f),
                unfocusedContainerColor = Color.White.copy(alpha = 0.05f),
                focusedBorderColor = Color(0xFF06B6D4),
                unfocusedBorderColor = Color.White.copy(alpha = 0.2f),
                cursorColor = Color(0xFF06B6D4)
            ),
            singleLine = true
        )

        Spacer(modifier = Modifier.height(14.dp))

        if (statusMsg.isNotEmpty()) {
            Text(statusMsg, color = Color(0xFF06B6D4), fontWeight = FontWeight.Medium, fontSize = 13.sp)
            Spacer(modifier = Modifier.height(8.dp))
        }

        Button(
            onClick = {
                downloadManager.downloadAudio(urlText) { success, _ ->
                    if (success) urlText = ""
                }
            },
            enabled = !isDownloading && urlText.isNotBlank(),
            modifier = Modifier.fillMaxWidth().height(50.dp),
            shape = RoundedCornerShape(16.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF06B6D4))
        ) {
            if (isDownloading) {
                CircularProgressIndicator(color = Color.White, modifier = Modifier.size(24.dp))
            } else {
                Icon(Icons.Default.ArrowDownward, contentDescription = null)
                Spacer(modifier = Modifier.width(8.dp))
                Text("MP3 Olarak İndir", fontWeight = FontWeight.Bold)
            }
        }
    }
}

// MARK: - Sohbet Sheet (Canlı Senkronizasyon + GIPHY)
@Composable
fun ChatSheet(chatManager: ChatManager, authManager: AuthManager, onDismiss: () -> Unit) {
    val currentUser by authManager.currentUser.collectAsState()
    val messages by chatManager.messages.collectAsState()
    val groups by chatManager.groups.collectAsState()
    var messageText by remember { mutableStateOf("") }
    var showGiphyPicker by remember { mutableStateOf(false) }

    SheetContainer(title = "Sohbetler & Topluluk", onDismiss = onDismiss) {
        // Grup / Kanal Seçici Barı
        Row(
            modifier = Modifier.fillMaxWidth().padding(bottom = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            groups.forEach { group ->
                Box(
                    modifier = Modifier
                        .liquidGlass(shape = RoundedCornerShape(12.dp))
                        .padding(horizontal = 12.dp, vertical = 6.dp)
                ) {
                    Text(group.name, color = Color(0xFF06B6D4), fontSize = 12.sp, fontWeight = FontWeight.Bold)
                }
            }
        }

        // Mesaj Listesi
        LazyColumn(
            modifier = Modifier.weight(1f).fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            if (messages.isEmpty()) {
                item {
                    Box(modifier = Modifier.fillMaxWidth().padding(top = 40.dp), contentAlignment = Alignment.Center) {
                        Text("Henüz mesaj yok. İlk mesajı siz gönderin!", color = Color.White.copy(alpha = 0.5f), fontSize = 13.sp)
                    }
                }
            } else {
                items(messages) { msg ->
                    val isMe = msg.senderId == currentUser.id
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = if (isMe) Arrangement.End else Arrangement.Start
                    ) {
                        Column(
                            modifier = Modifier
                                .liquidGlass(
                                    shape = RoundedCornerShape(14.dp),
                                    backgroundColor = if (isMe) Color(0x6606B6D4) else Color.White.copy(alpha = 0.1f)
                                )
                                .padding(10.dp)
                                .widthIn(max = 260.dp)
                        ) {
                            if (!isMe) {
                                Text(msg.senderName, color = Color(0xFF06B6D4), fontSize = 11.sp, fontWeight = FontWeight.Bold)
                            }
                            if (!msg.gifUrl.isNullOrBlank()) {
                                AsyncImage(
                                    model = msg.gifUrl,
                                    contentDescription = "GIF",
                                    modifier = Modifier.fillMaxWidth().height(140.dp).clip(RoundedCornerShape(8.dp)),
                                    contentScale = ContentScale.Crop
                                )
                            }
                            if (msg.text.isNotBlank()) {
                                Text(msg.text, color = Color.White, fontSize = 13.sp)
                            }
                        }
                    }
                }
            }
        }

        // Metin Yazma & GIPHY Buton Barı
        Row(
            modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            // GIPHY GIF Seçme Butonu
            IconButton(
                onClick = { showGiphyPicker = true },
                modifier = Modifier.size(44.dp).liquidGlassCircle()
            ) {
                Text("GIF", color = Color(0xFF06B6D4), fontWeight = FontWeight.Black, fontSize = 12.sp)
            }

            // Metin Giriş Alanı (Doğrudan tıklanır, klavye açılır)
            OutlinedTextField(
                value = messageText,
                onValueChange = { messageText = it },
                placeholder = { Text("Mesaj yazın...", color = Color.White.copy(alpha = 0.4f)) },
                modifier = Modifier.weight(1f),
                shape = RoundedCornerShape(20.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedTextColor = Color.White,
                    unfocusedTextColor = Color.White,
                    focusedContainerColor = Color.White.copy(alpha = 0.08f),
                    unfocusedContainerColor = Color.White.copy(alpha = 0.05f),
                    focusedBorderColor = Color(0xFF06B6D4),
                    unfocusedBorderColor = Color.White.copy(alpha = 0.15f),
                    cursorColor = Color(0xFF06B6D4)
                ),
                maxLines = 3
            )

            // Gönder Butonu
            IconButton(
                onClick = {
                    if (messageText.isNotBlank()) {
                        chatManager.sendTextMessage(messageText, currentUser.id, currentUser.displayName)
                        messageText = ""
                    }
                },
                modifier = Modifier.size(44.dp).liquidGlassCircle()
            ) {
                Icon(Icons.Default.Send, contentDescription = "Gönder", tint = Color(0xFF06B6D4))
            }
        }
    }

    if (showGiphyPicker) {
        GiphyPickerDialog(
            onDismiss = { showGiphyPicker = false },
            onSelectGif = { url ->
                chatManager.sendGifMessage(url, currentUser.id, currentUser.displayName)
                showGiphyPicker = false
            }
        )
    }
}

// GIPHY GIF Seçici Dialog
@Composable
fun GiphyPickerDialog(onDismiss: () -> Unit, onSelectGif: (String) -> Unit) {
    var searchQuery by remember { mutableStateOf("") }
    var gifUrls by remember { mutableStateOf<List<String>>(emptyList()) }
    val cloudService = CloudService.getInstance(androidx.compose.ui.platform.LocalContext.current)

    LaunchedEffect(searchQuery) {
        cloudService.searchGiphyGifs(searchQuery) { results ->
            gifUrls = results
        }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("GIPHY GIF Seç") },
        text = {
            Column(modifier = Modifier.fillMaxWidth().height(350.dp)) {
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = { searchQuery = it },
                    placeholder = { Text("GIF ara (örn: music, vibe)...") },
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(12.dp),
                    singleLine = true
                )
                Spacer(modifier = Modifier.height(10.dp))
                LazyVerticalGrid(columns = GridCells.Fixed(2), modifier = Modifier.weight(1f)) {
                    items(gifUrls) { url ->
                        AsyncImage(
                            model = url,
                            contentDescription = null,
                            modifier = Modifier
                                .padding(4.dp)
                                .height(90.dp)
                                .clip(RoundedCornerShape(8.dp))
                                .clickable { onSelectGif(url) },
                            contentScale = ContentScale.Crop
                        )
                    }
                }
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) { Text("Kapat") }
        }
    )
}

// MARK: - Profil & Gizli Admin Sheet
@Composable
fun ProfileSheet(authManager: AuthManager, onDismiss: () -> Unit) {
    val haptic = LocalHapticFeedback.current
    val currentUser by authManager.currentUser.collectAsState()
    var usernameInput by remember { mutableStateOf("") }
    var showAdminDialog by remember { mutableStateOf(false) }
    var secretKeyInput by remember { mutableStateOf("") }
    var tapCount by remember { mutableStateOf(0) }

    SheetContainer(title = "Hesap & Topluluk", onDismiss = onDismiss) {
        Column(
            modifier = Modifier.fillMaxWidth().liquidGlass(shape = RoundedCornerShape(20.dp)).padding(16.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Box(
                modifier = Modifier.size(60.dp).liquidGlassCircle(),
                contentAlignment = Alignment.Center
            ) {
                Text(currentUser.displayName.take(1).uppercase(), color = Color.White, fontWeight = FontWeight.Bold, fontSize = 24.sp)
            }
            Spacer(modifier = Modifier.height(6.dp))
            Text(currentUser.displayName, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 18.sp)
            Text(currentUser.role.title, color = Color(0xFF06B6D4), fontSize = 13.sp, fontWeight = FontWeight.Medium)
        }

        Spacer(modifier = Modifier.height(14.dp))

        if (currentUser.isGuest) {
            OutlinedTextField(
                value = usernameInput,
                onValueChange = { usernameInput = it },
                placeholder = { Text("Kullanıcı adınız", color = Color.White.copy(alpha = 0.5f)) },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(16.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedTextColor = Color.White,
                    unfocusedTextColor = Color.White,
                    focusedContainerColor = Color.White.copy(alpha = 0.08f),
                    unfocusedContainerColor = Color.White.copy(alpha = 0.05f),
                    focusedBorderColor = Color(0xFF06B6D4),
                    unfocusedBorderColor = Color.White.copy(alpha = 0.2f),
                    cursorColor = Color(0xFF06B6D4)
                ),
                singleLine = true
            )
            Spacer(modifier = Modifier.height(8.dp))
            Button(
                onClick = {
                    if (usernameInput.isNotBlank()) {
                        authManager.register(usernameInput, usernameInput)
                        usernameInput = ""
                    }
                },
                modifier = Modifier.fillMaxWidth().height(48.dp),
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF06B6D4))
            ) {
                Text("Giriş Yap / Kaydol", fontWeight = FontWeight.Bold)
            }
        } else {
            Button(
                onClick = { authManager.logout() },
                modifier = Modifier.fillMaxWidth().height(48.dp),
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color.Red.copy(alpha = 0.6f))
            ) {
                Text("Misafir Moduna Geç")
            }
        }

        Spacer(modifier = Modifier.weight(1f))

        Text(
            text = "GlassPlayer v1.0 • Android Liquid Glass Engine",
            color = Color.White.copy(alpha = 0.35f),
            fontSize = 11.sp,
            modifier = Modifier
                .align(Alignment.CenterHorizontally)
                .clickable {
                    tapCount++
                    haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                    if (tapCount >= 5) {
                        tapCount = 0
                        showAdminDialog = true
                    }
                }
                .padding(vertical = 12.dp)
        )
    }

    if (showAdminDialog) {
        AlertDialog(
            onDismissRequest = { showAdminDialog = false },
            title = { Text("Sistem Doğrulaması") },
            text = {
                OutlinedTextField(
                    value = secretKeyInput,
                    onValueChange = { secretKeyInput = it },
                    placeholder = { Text("Güvenlik Anahtarı") },
                    shape = RoundedCornerShape(12.dp)
                )
            },
            confirmButton = {
                Button(onClick = {
                    authManager.unlockAdmin(secretKeyInput)
                    secretKeyInput = ""
                    showAdminDialog = false
                }) { Text("Onayla") }
            },
            dismissButton = {
                TextButton(onClick = { showAdminDialog = false }) { Text("İptal") }
            }
        )
    }
}

// Ortak Sheet Kabı (IME / Klavye Padding Korumalı)
@Composable
fun SheetContainer(title: String, onDismiss: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.75f)),
        contentAlignment = Alignment.BottomCenter
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .fillMaxHeight(0.88f)
                .imePadding() // KLAVYE AÇILDIĞINDA TÜM METİN ALANLARINI YUKARI KAYDIRIR
                .navigationBarsPadding()
                .liquidGlass(shape = RoundedCornerShape(topStart = 32.dp, topEnd = 32.dp))
                .padding(horizontal = 20.dp, vertical = 16.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(title, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 20.sp)
                IconButton(onClick = onDismiss, modifier = Modifier.size(36.dp).liquidGlassCircle()) {
                    Icon(Icons.Default.Close, contentDescription = "Kapat", tint = Color.White)
                }
            }
            content()
        }
    }
}
