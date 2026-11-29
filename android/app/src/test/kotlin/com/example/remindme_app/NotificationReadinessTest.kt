package com.example.remindme_app

import org.junit.Assert.assertEquals
import org.junit.Test

class NotificationReadinessTest {
    @Test fun deniedNotificationsAreBlocked() {
        assertEquals("blocked", NotificationReadiness(false, true, false).delivery)
    }

    @Test fun revokedExactAccessIsApproximateAndLaterGrantIsPrecise() {
        assertEquals("approximate", NotificationReadiness(true, false, false).delivery)
        assertEquals("precise", NotificationReadiness(true, true, false).delivery)
    }

    @Test fun blockedChannelOverridesExactAccess() {
        assertEquals("blocked", NotificationReadiness(true, true, true).delivery)
    }
}
