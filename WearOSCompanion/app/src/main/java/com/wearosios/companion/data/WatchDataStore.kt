package com.wearosios.companion.data

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

class WatchDataStore(context: Context) {
    private val preferences = context.getSharedPreferences("wearos_bridge_store", Context.MODE_PRIVATE)
    private val contacts = linkedMapOf<String, JSONObject>()

    val deviceID: String
        get() {
            val existing = preferences.getString(KEY_DEVICE_ID, null)
            if (existing != null) return existing
            return UUID.randomUUID().toString().also {
                preferences.edit().putString(KEY_DEVICE_ID, it).apply()
            }
        }

    val contactCount: Int
        get() = contacts.size

    init {
        loadContacts()
    }

    fun applyContactBatch(message: JSONObject): Int {
        val batchNumber = message.optInt("batchNumber", 1)
        if (batchNumber == 1) contacts.clear()

        val values = message.optJSONArray("contacts") ?: JSONArray()
        for (index in 0 until values.length()) {
            val contact = values.optJSONObject(index) ?: continue
            val identifier = contact.optString("identifier")
            if (identifier.isNotBlank()) contacts[identifier] = compact(contact)
        }
        persistContacts()
        return contacts.size
    }

    fun applyContactUpdate(message: JSONObject): Int {
        val identifier = message.optString("identifier")
        if (identifier.isNotBlank()) contacts[identifier] = compact(message)
        persistContacts()
        return contacts.size
    }

    fun deleteContact(identifier: String): Int {
        contacts.remove(identifier)
        persistContacts()
        return contacts.size
    }

    private fun compact(source: JSONObject): JSONObject {
        return JSONObject().apply {
            put("identifier", source.optString("identifier"))
            put("givenName", source.optString("givenName"))
            put("familyName", source.optString("familyName"))
            put("nickname", source.optString("nickname"))
            put("phoneNumbers", source.optJSONArray("phoneNumbers") ?: JSONArray())
            put("emailAddresses", source.optJSONArray("emailAddresses") ?: JSONArray())
        }
    }

    private fun loadContacts() {
        val raw = preferences.getString(KEY_CONTACTS, null) ?: return
        runCatching {
            val array = JSONArray(raw)
            for (index in 0 until array.length()) {
                val contact = array.optJSONObject(index) ?: continue
                val identifier = contact.optString("identifier")
                if (identifier.isNotBlank()) contacts[identifier] = contact
            }
        }.onFailure {
            contacts.clear()
            preferences.edit().remove(KEY_CONTACTS).apply()
        }
    }

    private fun persistContacts() {
        val array = JSONArray()
        contacts.values.forEach(array::put)
        preferences.edit().putString(KEY_CONTACTS, array.toString()).apply()
    }

    private companion object {
        const val KEY_DEVICE_ID = "device_id"
        const val KEY_CONTACTS = "contacts"
    }
}
