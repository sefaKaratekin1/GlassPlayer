package com.citadel.glassplayer.manager

import android.content.Context
import com.citadel.glassplayer.model.UserProfile
import com.citadel.glassplayer.model.UserRole
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.security.MessageDigest

class AuthManager private constructor(private val context: Context) {
    companion object {
        @Volatile
        private var instance: AuthManager? = null
        fun getInstance(context: Context): AuthManager {
            return instance ?: synchronized(this) {
                instance ?: AuthManager(context.applicationContext).also { instance = it }
            }
        }
    }

    private val prefs = context.getSharedPreferences("glass_auth_prefs", Context.MODE_PRIVATE)
    private val gson = Gson()

    // SHA-256 Hash of GP_ADMIN_MASTER_2026
    private val adminHash = "0fbb93c851da4ec21dc2af433cfe5c4d8fc7bcedd6cf2d2e0f2af9bc90c6aab6"

    private val guestUser = UserProfile(
        username = "misafir",
        displayName = "Misafir Dinleyici",
        role = UserRole.LISTENER,
        bio = "İnternetsiz müzik dinliyor",
        isGuest = true
    )

    private val _currentUser = MutableStateFlow(guestUser)
    val currentUser = _currentUser.asStateFlow()

    private val _allUsers = MutableStateFlow<List<UserProfile>>(emptyList())
    val allUsers = _allUsers.asStateFlow()

    private val _isAdminSessionActive = MutableStateFlow(false)
    val isAdminSessionActive = _isAdminSessionActive.asStateFlow()

    init {
        loadData()
    }

    fun loginAsGuest() {
        _currentUser.value = guestUser
        _isAdminSessionActive.value = false
        saveCurrentUser()
    }

    fun register(username: String, displayName: String, bio: String = "") {
        val cleanUser = username.trim().lowercase()
        val cleanName = displayName.trim().ifEmpty { cleanUser }

        if (cleanUser.isEmpty()) return

        val existing = _allUsers.value.find { it.username == cleanUser }
        if (existing != null) {
            _currentUser.value = existing
            saveCurrentUser()
            return
        }

        val newUser = UserProfile(
            username = cleanUser,
            displayName = cleanName,
            role = UserRole.LISTENER,
            bio = bio,
            isGuest = false
        )

        val updated = _allUsers.value.toMutableList().apply { add(newUser) }
        _allUsers.value = updated
        _currentUser.value = newUser

        saveAllUsers()
        saveCurrentUser()
    }

    fun logout() {
        loginAsGuest()
    }

    fun unlockAdmin(secretKey: String): Boolean {
        val md = MessageDigest.getInstance("SHA-256")
        val bytes = md.digest(secretKey.trim().toByteArray(Charsets.UTF_8))
        val hash = bytes.joinToString("") { "%02x".format(it) }

        return if (hash == adminHash) {
            _isAdminSessionActive.value = true
            _currentUser.value = _currentUser.value.copy(
                role = UserRole.ADMIN,
                isVerifiedArtist = true
            )
            saveCurrentUser()
            true
        } else {
            false
        }
    }

    fun promoteToArtist(userId: String) {
        if (!_isAdminSessionActive.value && _currentUser.value.role != UserRole.ADMIN) return

        val updated = _allUsers.value.map {
            if (it.id == userId) it.copy(role = UserRole.ARTIST, isVerifiedArtist = true) else it
        }
        _allUsers.value = updated
        if (_currentUser.value.id == userId) {
            _currentUser.value = _currentUser.value.copy(role = UserRole.ARTIST, isVerifiedArtist = true)
        }
        saveAllUsers()
    }

    fun demoteFromArtist(userId: String) {
        if (!_isAdminSessionActive.value && _currentUser.value.role != UserRole.ADMIN) return

        val updated = _allUsers.value.map {
            if (it.id == userId) it.copy(role = UserRole.LISTENER, isVerifiedArtist = false) else it
        }
        _allUsers.value = updated
        if (_currentUser.value.id == userId) {
            _currentUser.value = _currentUser.value.copy(role = UserRole.LISTENER, isVerifiedArtist = false)
        }
        saveAllUsers()
    }

    fun toggleFollow(targetUserId: String) {
        val current = _currentUser.value
        if (current.id == targetUserId) return

        val following = current.followingUserIds
        val isFollowing = following.contains(targetUserId)

        if (isFollowing) {
            following.remove(targetUserId)
        } else {
            following.add(targetUserId)
        }

        val updatedUsers = _allUsers.value.map { u ->
            if (u.id == targetUserId) {
                u.copy(followerCount = (u.followerCount + if (isFollowing) -1 else 1).coerceAtLeast(0))
            } else u
        }
        _allUsers.value = updatedUsers
        _currentUser.value = current.copy()

        saveAllUsers()
        saveCurrentUser()
    }

    private fun saveCurrentUser() {
        prefs.edit().putString("current_user", gson.toJson(_currentUser.value)).apply()
    }

    private fun saveAllUsers() {
        prefs.edit().putString("all_users", gson.toJson(_allUsers.value)).apply()
    }

    private fun loadData() {
        val userJson = prefs.getString("current_user", null)
        if (userJson != null) {
            try {
                _currentUser.value = gson.fromJson(userJson, UserProfile::class.java)
                _isAdminSessionActive.value = _currentUser.value.role == UserRole.ADMIN
            } catch (_: Exception) {}
        }

        val allJson = prefs.getString("all_users", null)
        if (allJson != null) {
            try {
                val type = object : TypeToken<List<UserProfile>>() {}.type
                _allUsers.value = gson.fromJson(allJson, type)
            } catch (_: Exception) {}
        }
    }
}
