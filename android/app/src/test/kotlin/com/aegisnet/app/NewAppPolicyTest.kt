package com.aegisnet.app

import com.aegisnet.app.NewAppPolicy.BLOCK
import com.aegisnet.app.NewAppPolicy.EXCLUDE
import com.aegisnet.app.NewAppPolicy.FILTER
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NewAppPolicyTest {
    private val own = "com.aegisnet.app"

    @Test
    fun unknownOrMissingPolicyMeansFilter() {
        assertEquals(FILTER, NewAppPolicy.parse(null, perAppSupported = true))
        assertEquals(FILTER, NewAppPolicy.parse("firewall", perAppSupported = true))
        assertEquals(EXCLUDE, NewAppPolicy.parse(EXCLUDE, perAppSupported = true))
        assertEquals(BLOCK, NewAppPolicy.parse(BLOCK, perAppSupported = true))
    }

    @Test
    fun blockingNeedsAndroid10() {
        assertEquals(FILTER, NewAppPolicy.parse(BLOCK, perAppSupported = false))
        assertEquals(EXCLUDE, NewAppPolicy.parse(EXCLUDE, perAppSupported = false))
    }

    @Test
    fun theDefaultDoesNothingAndSaysNothing() {
        assertNull(NewAppPolicy.planFor("com.game", own, false, null, FILTER, notify = false))
    }

    @Test
    fun filterWithNotificationsOnOnlyTells() {
        val plan = NewAppPolicy.planFor("com.game", own, false, null, FILTER, notify = true)
        assertEquals(NewAppPolicy.Plan(FILTER, record = false, notify = true), plan)
    }

    @Test
    fun excludingOrBlockingIsAlwaysTold() {
        assertEquals(
            NewAppPolicy.Plan(EXCLUDE, record = true, notify = true),
            NewAppPolicy.planFor("com.game", own, false, null, EXCLUDE, notify = false),
        )
        assertEquals(
            NewAppPolicy.Plan(BLOCK, record = true, notify = true),
            NewAppPolicy.planFor("com.game", own, false, null, BLOCK, notify = false),
        )
    }

    @Test
    fun updatesThisAppAndAppsWithAChoiceAreLeftAlone() {
        assertNull(NewAppPolicy.planFor("com.game", own, true, null, BLOCK, notify = true))
        assertNull(NewAppPolicy.planFor(own, own, false, null, BLOCK, notify = true))
        // Reinstalling an app the user blocked keeps it blocked, not excluded.
        assertNull(NewAppPolicy.planFor("com.game", own, false, BLOCK, EXCLUDE, notify = true))
        assertNull(NewAppPolicy.planFor("com.game", own, false, EXCLUDE, BLOCK, notify = true))
    }

    @Test
    fun theButtonsOfferTheOtherChoices() {
        assertEquals(
            listOf(EXCLUDE, BLOCK),
            NewAppPolicy.actionsFor(FILTER, appLockOn = false, perAppSupported = true),
        )
        assertEquals(
            listOf(FILTER, EXCLUDE),
            NewAppPolicy.actionsFor(BLOCK, appLockOn = false, perAppSupported = true),
        )
        assertEquals(
            listOf(EXCLUDE),
            NewAppPolicy.actionsFor(FILTER, appLockOn = false, perAppSupported = false),
        )
    }

    @Test
    fun withTheAppLockOnTheButtonsOnlyTighten() {
        assertEquals(
            listOf(BLOCK),
            NewAppPolicy.actionsFor(FILTER, appLockOn = true, perAppSupported = true),
        )
        assertEquals(
            listOf(FILTER, BLOCK),
            NewAppPolicy.actionsFor(EXCLUDE, appLockOn = true, perAppSupported = true),
        )
        assertEquals(
            emptyList<String>(),
            NewAppPolicy.actionsFor(BLOCK, appLockOn = true, perAppSupported = true),
        )
    }

    @Test
    fun aChoiceIsTakenUnlessTheLockForbidsIt() {
        assertTrue(NewAppPolicy.accepts(BLOCK, FILTER, appLockOn = false, perAppSupported = true))
        assertFalse(NewAppPolicy.accepts(BLOCK, FILTER, appLockOn = true, perAppSupported = true))
        assertFalse(NewAppPolicy.accepts(FILTER, EXCLUDE, appLockOn = true, perAppSupported = true))
        assertTrue(NewAppPolicy.accepts(FILTER, BLOCK, appLockOn = true, perAppSupported = true))
        assertFalse(NewAppPolicy.accepts(FILTER, BLOCK, appLockOn = false, perAppSupported = false))
        assertFalse(NewAppPolicy.accepts(FILTER, "firewall", appLockOn = false, perAppSupported = true))
    }

    @Test
    fun theChoicesDartKeepsAreRead() {
        assertEquals(
            mapOf("com.game" to BLOCK, "com.bank" to EXCLUDE),
            NewAppPolicy.parseChoices("com.game=block,com.bank=exclude"),
        )
        assertEquals(emptyMap<String, String>(), NewAppPolicy.parseChoices(null))
        assertEquals(emptyMap<String, String>(), NewAppPolicy.parseChoices("junk,=block,a.b=nope"))
    }

    @Test
    fun aWaitingChoiceWinsOverTheSavedOne() {
        val saved = mapOf("com.game" to BLOCK)
        assertEquals(EXCLUDE, NewAppPolicy.choiceOf("com.game", saved, emptySet(), mapOf("com.game" to EXCLUDE)))
        assertEquals(BLOCK, NewAppPolicy.choiceOf("com.game", saved, emptySet(), emptyMap()))
        // Left out in the tunnel's own list, from before Dart said so.
        assertEquals(EXCLUDE, NewAppPolicy.choiceOf("com.bank", saved, setOf("com.bank"), emptyMap()))
        assertNull(NewAppPolicy.choiceOf("com.chat", saved, emptySet(), emptyMap()))
    }

    @Test
    fun waitingChoicesShapeTheTunnelsExclusions() {
        val next = NewAppPolicy.withChoices(
            listOf("com.bank", "com.chat"),
            mapOf("com.game" to EXCLUDE, "com.bank" to BLOCK, "com.chat" to FILTER),
        )
        assertEquals(setOf("com.game"), next.toSet())
        assertEquals(
            setOf("com.bank"),
            NewAppPolicy.withChoices(listOf("com.bank"), emptyMap()).toSet(),
        )
    }

    @Test
    fun theNotificationTextFallsBackToEnglish() {
        val texts = NewAppPolicy.texts { key -> if (key == "title") "Ứng dụng mới: %s" else null }
        assertEquals("Ứng dụng mới: Game", texts.title("Game"))
        assertEquals(NewAppPolicy.ENGLISH.getValue("block"), texts.state(BLOCK))
        assertEquals(NewAppPolicy.ENGLISH.getValue("action_exclude"), texts.action(EXCLUDE))
    }

    @Test
    fun anAppInstalledAgainHasItsChoiceAppliedToItsNewUid() {
        // A new install gets a new UID, which blocking and the VPN's
        // exclusions are keyed on.
        assertEquals(BLOCK, NewAppPolicy.reapplyFor("com.game", own, false, BLOCK))
        assertEquals(EXCLUDE, NewAppPolicy.reapplyFor("com.game", own, false, EXCLUDE))
    }

    @Test
    fun updatesNewAppsAndThisAppNeedNothingReapplied() {
        assertNull(NewAppPolicy.reapplyFor("com.game", own, true, BLOCK))
        assertNull(NewAppPolicy.reapplyFor("com.game", own, false, null))
        assertNull(NewAppPolicy.reapplyFor(own, own, false, BLOCK))
    }
}
