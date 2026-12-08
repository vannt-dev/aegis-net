package com.aegisnet.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AutomationTest {
    private val ready = Automation.State(
        allowed = true,
        tunnelUp = true,
        appLocked = false,
        consentGranted = { true },
    )

    private fun refused(code: String) = Automation.Decision.Refuse(code)

    @Test
    fun everyCommandIsRefusedWhileTheSettingIsOff() {
        val off = ready.copy(allowed = false)
        for (action in listOf(
            Automation.ACTION_ON,
            Automation.ACTION_OFF,
            Automation.ACTION_PAUSE,
            Automation.ACTION_STATUS,
            "something.else",
        )) {
            assertEquals(
                refused(Automation.ERROR_DISABLED),
                Automation.decide(action, 5, off),
            )
        }
    }

    @Test
    fun unknownOrMissingActionIsRefused() {
        assertEquals(
            refused(Automation.ERROR_UNKNOWN_ACTION),
            Automation.decide("com.aegisnet.app.START", null, ready),
        )
        assertEquals(
            refused(Automation.ERROR_UNKNOWN_ACTION),
            Automation.decide(null, null, ready),
        )
    }

    @Test
    fun statusIsAnsweredWhenAllowed() {
        assertEquals(
            Automation.Decision.Run(Automation.Command.STATUS),
            Automation.decide(Automation.ACTION_STATUS, null, ready.copy(tunnelUp = false)),
        )
    }

    @Test
    fun turningOnNeedsTheVpnConsent() {
        val noConsent = ready.copy(tunnelUp = false, consentGranted = { false })
        assertEquals(
            refused(Automation.ERROR_CONSENT_MISSING),
            Automation.decide(Automation.ACTION_ON, null, noConsent),
        )
        assertEquals(
            Automation.Decision.Run(Automation.Command.ON),
            Automation.decide(Automation.ACTION_ON, null, ready.copy(tunnelUp = false)),
        )
    }

    @Test
    fun turningOnIsAllowedWithTheAppLockOn() {
        assertEquals(
            Automation.Decision.Run(Automation.Command.ON),
            Automation.decide(Automation.ACTION_ON, null, ready.copy(appLocked = true)),
        )
    }

    @Test
    fun turningOffOrPausingIsRefusedWithTheAppLockOn() {
        val locked = ready.copy(appLocked = true)
        assertEquals(
            refused(Automation.ERROR_APP_LOCKED),
            Automation.decide(Automation.ACTION_OFF, null, locked),
        )
        assertEquals(
            refused(Automation.ERROR_APP_LOCKED),
            Automation.decide(Automation.ACTION_PAUSE, 5, locked),
        )
    }

    @Test
    fun turningOffWhenAlreadyOffIsFine() {
        assertEquals(
            Automation.Decision.Run(Automation.Command.OFF),
            Automation.decide(Automation.ACTION_OFF, null, ready.copy(tunnelUp = false)),
        )
    }

    @Test
    fun pauseNeedsMinutes() {
        assertEquals(
            refused(Automation.ERROR_MISSING_MINUTES),
            Automation.decide(Automation.ACTION_PAUSE, null, ready),
        )
    }

    @Test
    fun pauseMinutesMustBeAWholeNumber() {
        for (bad in listOf("ten", "", "5.5", 5.5, true)) {
            assertEquals(
                "for $bad",
                refused(Automation.ERROR_INVALID_MINUTES),
                Automation.decide(Automation.ACTION_PAUSE, bad, ready),
            )
        }
    }

    @Test
    fun pauseMinutesMustBeWithinTheOfferedRange() {
        for (bad in listOf(0, -1, 61, 1_000_000L, "61")) {
            assertEquals(
                "for $bad",
                refused(Automation.ERROR_MINUTES_OUT_OF_RANGE),
                Automation.decide(Automation.ACTION_PAUSE, bad, ready),
            )
        }
    }

    @Test
    fun pauseAcceptsMinutesAsIntLongOrText() {
        assertEquals(
            Automation.Decision.Run(Automation.Command.PAUSE, 1),
            Automation.decide(Automation.ACTION_PAUSE, 1, ready),
        )
        assertEquals(
            Automation.Decision.Run(Automation.Command.PAUSE, 60),
            Automation.decide(Automation.ACTION_PAUSE, 60L, ready),
        )
        assertEquals(
            Automation.Decision.Run(Automation.Command.PAUSE, 15),
            Automation.decide(Automation.ACTION_PAUSE, " 15 ", ready),
        )
    }

    @Test
    fun pauseNeedsProtectionOn() {
        assertEquals(
            refused(Automation.ERROR_NOT_RUNNING),
            Automation.decide(Automation.ACTION_PAUSE, 5, ready.copy(tunnelUp = false)),
        )
    }

    @Test
    fun consentIsOnlyCheckedForTurningOn() {
        var asked = false
        val state = ready.copy(consentGranted = { asked = true; true })
        Automation.decide(Automation.ACTION_STATUS, null, state)
        Automation.decide(Automation.ACTION_OFF, null, state)
        Automation.decide(Automation.ACTION_PAUSE, 5, state)
        assertFalse(asked)
        Automation.decide(Automation.ACTION_ON, null, state)
        assertTrue(asked)
    }

    @Test
    fun pauseLengthMatchesTheAppsLongestPause() {
        assertEquals(PauseWindow.LONGEST_OFFERED_MS, Automation.MAX_PAUSE_MINUTES * 60_000L)
    }

    @Test
    fun statusDescribesAProtectedTunnel() {
        val now = 1_700_000_000_000L
        val status = Automation.status(
            tunnelUp = true, pausedUntilMs = 0L, networkIdle = false, lastError = null, nowMs = now,
        )
        assertEquals(true, status[Automation.EXTRA_RUNNING])
        assertEquals(true, status[Automation.EXTRA_PROTECTED])
        assertEquals(false, status[Automation.EXTRA_PAUSED])
        assertEquals(0L, status[Automation.EXTRA_PAUSED_UNTIL])
    }

    @Test
    fun statusDescribesAPause() {
        val now = 1_700_000_000_000L
        val until = now + 10 * 60_000L
        val status = Automation.status(
            tunnelUp = true, pausedUntilMs = until, networkIdle = false, lastError = null, nowMs = now,
        )
        assertEquals(true, status[Automation.EXTRA_RUNNING])
        assertEquals(false, status[Automation.EXTRA_PROTECTED])
        assertEquals(true, status[Automation.EXTRA_PAUSED])
        assertEquals(until, status[Automation.EXTRA_PAUSED_UNTIL])
    }

    @Test
    fun statusIgnoresAPauseThatIsOverOrWithoutATunnel() {
        val now = 1_700_000_000_000L
        val over = Automation.status(
            tunnelUp = true, pausedUntilMs = now - 1, networkIdle = false, lastError = null, nowMs = now,
        )
        assertEquals(false, over[Automation.EXTRA_PAUSED])
        assertEquals(true, over[Automation.EXTRA_PROTECTED])
        val down = Automation.status(
            tunnelUp = false, pausedUntilMs = now + 60_000L, networkIdle = false,
            lastError = "tunnel_permission_denied", nowMs = now,
        )
        assertEquals(false, down[Automation.EXTRA_RUNNING])
        assertEquals(false, down[Automation.EXTRA_PAUSED])
        assertEquals(false, down[Automation.EXTRA_PROTECTED])
        assertEquals("tunnel_permission_denied", down[Automation.EXTRA_LAST_ERROR])
    }

    @Test
    fun statusIsNotProtectedOnALeftOutNetwork() {
        val status = Automation.status(
            tunnelUp = true, pausedUntilMs = 0L, networkIdle = true, lastError = null, nowMs = 1L,
        )
        assertEquals(false, status[Automation.EXTRA_PROTECTED])
        assertEquals(true, status[Automation.EXTRA_NETWORK_LEFT_OUT])
    }
}
