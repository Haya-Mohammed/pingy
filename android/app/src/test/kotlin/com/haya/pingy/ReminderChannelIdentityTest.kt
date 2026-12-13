package com.haya.pingy

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class ReminderChannelIdentityTest {
    @Test fun vibrationAndSoundChangesCreateNewIdentities() {
        val original = ReminderChannelIdentity.id(7, "default", null, true)
        assertNotEquals(original, ReminderChannelIdentity.id(7, "default", null, false))
        assertNotEquals(original, ReminderChannelIdentity.id(7, "deviceUri", "content://tone/a", true))
        assertNotEquals(original, ReminderChannelIdentity.id(8, "default", null, true))
        assertEquals(original, ReminderChannelIdentity.id(7, "default", null, true))
    }

    @Test fun changedAppDefaultRevisionsOnlyDefaultReminders() {
        val oldDefault = ReminderChannelIdentity.id(7, "deviceUri", "content://tone/a", true)
        val newDefault = ReminderChannelIdentity.id(7, "deviceUri", "content://tone/b", true)
        assertNotEquals(oldDefault, newDefault)
        assertEquals(oldDefault, ReminderChannelIdentity.id(7, "deviceUri", "content://tone/a", true))
    }
}
