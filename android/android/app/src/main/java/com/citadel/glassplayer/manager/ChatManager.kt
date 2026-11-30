package com.citadel.glassplayer.manager

import android.content.Context
import com.citadel.glassplayer.model.ChatGroup
import com.citadel.glassplayer.model.ChatMessage
import com.citadel.glassplayer.service.CloudService
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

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
    private val cloudService = CloudService.getInstance(context)

    private val _groups = MutableStateFlow<List<ChatGroup>>(emptyList())
    val groups = _groups.asStateFlow()

    private val _messages = MutableStateFlow<List<ChatMessage>>(emptyList())
    val messages = _messages.asStateFlow()

    private val _activeGroupId = MutableStateFlow<String?>(null)
    val activeGroupId = _activeGroupId.asStateFlow()

    init {
        loadData()
        startCloudSyncLoop()
    }

    fun setActiveGroup(groupId: String?) {
        _activeGroupId.value = groupId
    }

    // 3 Saniyelik Canlı Sohbet Senkronizasyonu
    private fun startCloudSyncLoop() {
        CoroutineScope(Dispatchers.IO).launch {
            while (true) {
                cloudService.fetchMessages(_activeGroupId.value) { remoteMsgs ->
                    if (remoteMsgs.isNotEmpty()) {
                        val current = _messages.value.toMutableList()
                        for (rm in remoteMsgs) {
                            if (current.none { it.id == rm.id }) {
                                current.add(rm)
                            }
                        }
                        _messages.value = current.sortedBy { it.timestamp }
                        saveMessages()
                    }
                }

                cloudService.fetchGroups { remoteGroups ->
                    if (remoteGroups.isNotEmpty()) {
                        val current = _groups.value.toMutableList()
                        for (rg in remoteGroups) {
                            if (current.none { it.id == rg.id }) {
                                current.add(rg)
                            }
                        }
                        _groups.value = current
                        saveGroups()
                    }
                }

                delay(3000)
            }
        }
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

        cloudService.createGroup(newGroup) {}
    }

    fun sendTextMessage(text: String, senderId: String, senderName: String, groupId: String? = null, recipientId: String? = null) {
        val msg = ChatMessage(
            senderId = senderId,
            senderName = senderName,
            text = text.trim(),
            groupId = groupId ?: _activeGroupId.value,
            recipientId = recipientId
        )
        addMessage(msg)
        cloudService.sendMessage(msg) {}
    }

    fun sendGifMessage(gifUrl: String, senderId: String, senderName: String, groupId: String? = null, recipientId: String? = null) {
        val msg = ChatMessage(
            senderId = senderId,
            senderName = senderName,
            gifUrl = gifUrl,
            groupId = groupId ?: _activeGroupId.value,
            recipientId = recipientId
        )
        addMessage(msg)
        cloudService.sendMessage(msg) {}
    }

    private fun addMessage(msg: ChatMessage) {
        val updated = _messages.value.toMutableList().apply { add(msg) }
        _messages.value = updated
        saveMessages()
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
        if (_groups.value.isEmpty()) {
            _groups.value = listOf(
                ChatGroup(name = "Müzik Kulübü", description = "Genel müzik sohbet odası", createdBy = "system")
            )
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
