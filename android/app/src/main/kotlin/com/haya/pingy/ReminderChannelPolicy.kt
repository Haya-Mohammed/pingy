package com.haya.pingy

internal data class NextChannelSettings(val sound: String?, val importance: Int)

internal object ReminderChannelPolicy {
    fun wasUserSoundChanged(currentSound: String?, createdSound: String?): Boolean =
        currentSound != createdSound

    fun next(
        requestedSound: String?,
        oldSound: String?,
        userSetSound: Boolean,
        oldImportance: Int?
    ) = NextChannelSettings(
        sound = if (userSetSound) oldSound else requestedSound,
        importance = oldImportance ?: 4
    )
}
