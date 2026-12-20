package com.aegisnet.app

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class UpdateRestoreTest {
    @Test
    fun restoresOnlyWhatWasOnSinceTheLastBoot() {
        assertTrue(UpdateRestore.sameBoot(saved = 7, current = 7))
        // Rebooted since: protection was off when the update came.
        assertFalse(UpdateRestore.sameBoot(saved = 7, current = 8))
        // Turned off by the user, or never on.
        assertFalse(UpdateRestore.sameBoot(saved = null, current = 7))
    }

    @Test
    fun aSystemWithoutABootCountStillRestores() {
        assertTrue(UpdateRestore.sameBoot(saved = -1, current = -1))
    }
}
