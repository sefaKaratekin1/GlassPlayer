package com.citadel.glassplayer.model

import android.net.Uri
import java.util.UUID

data class AudioTrack(
    val id: String = UUID.randomUUID().toString(),
    val uri: Uri,
    val title: String,
    val artist: String,
    val durationMs: Long = 0L,
    val artworkUri: Uri? = null
) {
    val formattedDuration: String
        get() {
            val totalSeconds = durationMs / 1000
            val minutes = totalSeconds / 60
            val seconds = totalSeconds % 60
            return "%d:%02d".format(minutes, seconds)
        }
}

data class Playlist(
    val id: String = UUID.randomUUID().toString(),
    var name: String,
    var description: String = "",
    val trackUris: MutableList<String> = mutableListOf()
)

enum class UserRole(val title: String) {
    LISTENER("Dinleyici"),
    ARTIST("Sanatçı / Şarkıcı"),
    ADMIN("Yönetici (Admin)")
}

data class UserProfile(
    val id: String = UUID.randomUUID().toString(),
    val username: String,
    var displayName: String,
    var role: UserRole = UserRole.LISTENER,
    var bio: String = "",
    val followingUserIds: MutableList<String> = mutableListOf(),
    var followerCount: Int = 0,
    var isVerifiedArtist: Boolean = false,
    val isGuest: Boolean = false
) {
    val isArtist: Boolean
        get() = role == UserRole.ARTIST || role == UserRole.ADMIN || isVerifiedArtist
}

data class ChatMessage(
    val id: String = UUID.randomUUID().toString(),
    val senderId: String,
    val senderName: String,
    val text: String = "",
    val imageBase64: String? = null,
    val gifUrl: String? = null,
    val timestamp: Long = System.currentTimeMillis(),
    val groupId: String? = null,
    val recipientId: String? = null
)

data class ChatGroup(
    val id: String = UUID.randomUUID().toString(),
    val name: String,
    val description: String = "",
    val createdBy: String,
    val memberIds: MutableList<String> = mutableListOf()
)
