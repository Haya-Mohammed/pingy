package com.haya.pingy

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ReminderChannelPolicyTest {
    @Test fun userChosenSoundAndBlockedImportanceSurviveChannelRevision() {
        val result = ReminderChannelPolicy.next(
            requestedSound = "content://app/new",
            oldSound = "content://user/chosen",
            userSetSound = true,
            oldImportance = 0
        )
        assertEquals("content://user/chosen", result.sound)
        assertEquals(0, result.importance)
    }

    @Test fun appSoundChangesWhenUserHasNotOverriddenIt() {
        val result = ReminderChannelPolicy.next(
            requestedSound = "content://app/new",
            oldSound = "content://app/old",
            userSetSound = false,
            oldImportance = 4
        )
        assertEquals("content://app/new", result.sound)
        assertEquals(4, result.importance)
    }

    @Test fun olderAndroidDetectsAUserSoundChangeFromTheCreatedSound() {
        assertTrue(ReminderChannelPolicy.wasUserSoundChanged(
            currentSound = "content://user/chosen", createdSound = "content://app/original"
        ))
        assertFalse(ReminderChannelPolicy.wasUserSoundChanged(
            currentSound = "content://app/original", createdSound = "content://app/original"
        ))
    }
}
