package com.citadel.glassplayer.manager

import android.content.Context
import com.citadel.glassplayer.model.ChatGroup
import com.citadel.glassplayer.model.ChatMessage
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow

class ChatManager private constructor(private val context: Context) {
    companion object {
        @Volatile
        private var instance: ChatManager? = null
        fun getInstance(context: Context): ChatManager {
            return instance ?: synchronized(this) {
                instance ?: ChatManager(context.applicationContext).also { instance = it }
            }
        }
    }

    private val prefs = context.getSharedPreferences("glass_chat_prefs", Context.MODE_PRIVATE)
    private val gson = Gson()

    private val _groups = MutableStateFlow<List<ChatGroup>>(emptyList())
    val groups = _groups.asStateFlow()

    private val _messages = MutableStateFlow<List<ChatMessage>>(emptyList())
    val messages = _messages.asStateFlow()

    init {
        loadData()
    }

    fun createGroup(name: String, description: String, creatorId: String) {
        val newGroup = ChatGroup(
            name = name.trim(),
            description = description.trim(),
            createdBy = creatorId,
            memberIds = mutableListOf(creatorId)
        )
        val updated = _groups.value.toMutableList().apply { add(newGroup) }
        _groups.value = updated
        saveGroups()
    }

    fun sendTextMessage(text: String, senderId: String, senderName: String, groupId: String? = null, recipientId: String? = null) {
        val msg = ChatMessage(
            senderId = senderId,
            senderName = senderName,
            text = text.trim(),
            groupId = groupId,
            recipientId = recipientId
        )
        addMessage(msg)
    }

    fun sendGifMessage(gifUrl: String, senderId: String, senderName: String, groupId: String? = null, recipientId: String? = null) {
        val msg = ChatMessage(
            senderId = senderId,
            senderName = senderName,
            gifUrl = gifUrl,
            groupId = groupId,
            recipientId = recipientId
        )
        addMessage(msg)
    }

    fun sendImageMessage(base64: String, caption: String = "", senderId: String, senderName: String, groupId: String? = null, recipientId: String? = null) {
        val msg = ChatMessage(
            senderId = senderId,
            senderName = senderName,
            text = caption,
            imageBase64 = base64,
            groupId = groupId,
            recipientId = recipientId
        )
        addMessage(msg)
    }

    private fun addMessage(msg: ChatMessage) {
        val updated = _messages.value.toMutableList().apply { add(msg) }
        _messages.value = updated
        saveMessages()
    }

    fun getMessagesForGroup(groupId: String): List<ChatMessage> {
        return _messages.value.filter { it.groupId == groupId }
    }

    fun getMessagesBetween(userA: String, userB: String): List<ChatMessage> {
        return _messages.value.filter {
            (it.senderId == userA && it.recipientId == userB) || (it.senderId == userB && it.recipientId == userA)
        }
    }

    private fun saveGroups() {
        prefs.edit().putString("chat_groups", gson.toJson(_groups.value)).apply()
    }

    private fun saveMessages() {
        prefs.edit().putString("chat_messages", gson.toJson(_messages.value)).apply()
    }

    private fun loadData() {
        val groupsJson = prefs.getString("chat_groups", null)
        if (groupsJson != null) {
            try {
                val type = object : TypeToken<List<ChatGroup>>() {}.type
                _groups.value = gson.fromJson(groupsJson, type)
            } catch (_: Exception) {}
        }

        val msgsJson = prefs.getString("chat_messages", null)
        if (msgsJson != null) {
            try {
                val type = object : TypeToken<List<ChatMessage>>() {}.type
                _messages.value = gson.fromJson(msgsJson, type)
            } catch (_: Exception) {}
        }
    }
}
