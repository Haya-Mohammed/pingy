package com.haya.pingy

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class ReminderSoundResolverTest {
    @Test fun missingPickedAudioFallsBackAndRequestsRepair() {
        val picked = mapOf("type" to "pickedDocument", "uri" to "content://missing")
        val result = ReminderSoundResolver.resolve(picked, mapOf("type" to "default")) { false }
        assertEquals("default", result.type)
        assertTrue(result.repairRequired)
    }

    @Test fun appDefaultChangeAffectsOnlyRemindersUsingDefault() {
        val chosen = mapOf("type" to "deviceUri", "uri" to "content://chosen")
        val oldDefault = mapOf("type" to "deviceUri", "uri" to "content://old")
        val newDefault = mapOf("type" to "deviceUri", "uri" to "content://new")
        val readable: (String) -> Boolean = { true }
        assertEquals("content://old", ReminderSoundResolver.resolve(mapOf("type" to "default"), oldDefault, readable).uri)
        assertEquals("content://new", ReminderSoundResolver.resolve(mapOf("type" to "default"), newDefault, readable).uri)
        assertEquals("content://chosen", ReminderSoundResolver.resolve(chosen, newDefault, readable).uri)
    }
}
