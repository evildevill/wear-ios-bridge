package com.wearosios.companion.ancs

data class AncsNotification(
    val uid: Int,
    val event: NotificationEvent,
    val category: NotificationCategory,
    val flags: Int,
    val appIdentifier: String,
    val title: String,
    val message: String,
    val date: String = "",
    val positiveActionLabel: String = "",
    val negativeActionLabel: String = ""
)

enum class NotificationEvent {
    ADDED,
    MODIFIED,
    REMOVED;

    companion object {
        fun fromANCS(value: Int): NotificationEvent? = when (value) {
            0 -> ADDED
            1 -> MODIFIED
            2 -> REMOVED
            else -> null
        }
    }
}

enum class NotificationCategory {
    OTHER,
    INCOMING_CALL,
    MISSED_CALL,
    VOICEMAIL,
    SOCIAL,
    SCHEDULE,
    EMAIL,
    NEWS,
    HEALTH_FITNESS,
    BUSINESS_FINANCE,
    LOCATION,
    ENTERTAINMENT,
    MESSAGE;

    companion object {
        fun fromANCS(value: Int): NotificationCategory = entries.getOrNull(value) ?: OTHER
    }
}
