package com.aegisnet.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AutomationTest {
    private val tasker = "net.dinglisch.android.taskerm"

    /// An allowed app that Android identified as the sender.
    private val ready = Automation.State(
        allowed = true,
        allowedApps = setOf(tasker),
        sender = Automation.Sender(identified = listOf(tasker), claimed = null),
        tunnelUp = true,
        appLocked = false,
        consentGranted = { true },
    )

    private fun refused(code: String) = Automation.Decision.Refuse(code)

    private val everyAction = listOf(
        Automation.ACTION_ON,
        Automation.ACTION_OFF,
        Automation.ACTION_PAUSE,
        Automation.ACTION_STATUS,
    )

    @Test
    fun anUnidentifiedSenderThatNamesNoAppIsRefused() {
        val unknown = ready.copy(sender = Automation.Sender(identified = emptyList(), claimed = null))
        for (action in everyAction) {
            assertEquals(refused(Automation.ERROR_SENDER_UNKNOWN), Automation.decide(action, 5, unknown))
        }
        val blank = ready.copy(sender = Automation.Sender(identified = emptyList(), claimed = "  "))
        assertEquals(
            refused(Automation.ERROR_SENDER_UNKNOWN),
            Automation.decide(Automation.ACTION_ON, null, blank),
        )
    }

    @Test
    fun anIdentifiedSenderOffTheListIsRefused() {
        val other = ready.copy(sender = Automation.Sender(listOf("com.example.other"), claimed = null))
        for (action in everyAction) {
            assertEquals(refused(Automation.ERROR_SENDER_NOT_ALLOWED), Automation.decide(action, 5, other))
        }
    }

    @Test
    fun anIdentifiedSenderCannotClaimToBeAnotherApp() {
        val other = ready.copy(sender = Automation.Sender(listOf("com.example.other"), claimed = tasker))
        assertEquals(
            refused(Automation.ERROR_SENDER_NOT_ALLOWED),
            Automation.decide(Automation.ACTION_OFF, null, other),
        )
    }

    @Test
    fun anEmptyListAllowsNobody() {
        val empty = ready.copy(allowedApps = emptySet())
        assertEquals(
            refused(Automation.ERROR_SENDER_NOT_ALLOWED),
            Automation.decide(Automation.ACTION_STATUS, null, empty),
        )
        val claimed = empty.copy(sender = Automation.Sender(emptyList(), claimed = tasker))
        assertEquals(
            refused(Automation.ERROR_SENDER_NOT_ALLOWED),
            Automation.decide(Automation.ACTION_ON, null, claimed),
        )
    }

    @Test
    fun anyAppOfASharedUidMayBeTheAllowedOne() {
        val shared = ready.copy(sender = Automation.Sender(listOf("com.example.a", tasker), null))
        assertEquals(
            Automation.Decision.Run(Automation.Command.OFF),
            Automation.decide(Automation.ACTION_OFF, null, shared),
        )
    }

    @Test
    fun anUnidentifiedSenderNamingAnAllowedAppMayOnlyTurnProtectionOn() {
        val claimed = ready.copy(
            tunnelUp = false,
            sender = Automation.Sender(identified = emptyList(), claimed = " $tasker "),
        )
        assertEquals(
            Automation.Decision.Run(Automation.Command.ON),
            Automation.decide(Automation.ACTION_ON, null, claimed),
        )
        for (action in listOf(Automation.ACTION_OFF, Automation.ACTION_PAUSE, Automation.ACTION_STATUS)) {
            assertEquals(
                "for $action",
                refused(Automation.ERROR_SENDER_UNKNOWN),
                Automation.decide(action, 5, claimed.copy(tunnelUp = true)),
            )
        }
    }

    @Test
    fun anUnidentifiedSenderNamingAnotherAppIsRefused() {
        val claimed = ready.copy(sender = Automation.Sender(emptyList(), claimed = "com.example.other"))
        assertEquals(
            refused(Automation.ERROR_SENDER_NOT_ALLOWED),
            Automation.decide(Automation.ACTION_ON, null, claimed),
        )
    }

    @Test
    fun onlyAnIdentifiedAllowedSenderReadsTheStatus() {
        assertTrue(Automation.mayReadStatus(ready))
        assertFalse(Automation.mayReadStatus(ready.copy(allowed = false)))
        assertFalse(Automation.mayReadStatus(ready.copy(allowedApps = emptySet())))
        assertFalse(
            Automation.mayReadStatus(ready.copy(sender = Automation.Sender(emptyList(), tasker))),
        )
    }

    @Test
    fun theAllowedListIsReadFromTheSavedText() {
        assertEquals(setOf("a.b", "c.d"), Automation.parseAllowedApps(" a.b, ,c.d,a.b ,"))
        assertEquals(emptySet<String>(), Automation.parseAllowedApps(null))
        assertEquals(emptySet<String>(), Automation.parseAllowedApps(""))
    }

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
        // Nothing is said about the sender either.
        val offUnknown = off.copy(sender = Automation.Sender(emptyList(), null))
        assertEquals(
            refused(Automation.ERROR_DISABLED),
            Automation.decide(Automation.ACTION_STATUS, null, offUnknown),
        )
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
