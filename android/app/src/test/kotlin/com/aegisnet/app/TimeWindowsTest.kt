package com.aegisnet.app

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TimeWindowsTest {
    private val nowSecs = 1_700_000_000L
    private fun due(stored: String?, hour: Int, minute: Int = 0) =
        TimeWindows.isDue(stored, hour * 60 + minute, nowSecs)

    @Test
    fun nothingStoredIsNeverDue() {
        assertFalse(due(null, 12))
        assertFalse(due("", 12))
    }

    @Test
    fun dueWhenTheTimeStartsAndItsNotApplied() {
        // 17:00 to 19:00
        assertFalse(due("1020-1140:0", 16, 59))
        assertTrue(due("1020-1140:0", 17))
        assertTrue(due("1020-1140:0", 18, 59))
        assertFalse(due("1020-1140:0", 19))
    }

    @Test
    fun dueWhenTheTimeIsOverAndStillApplied() {
        assertFalse(due("1020-1140:1", 18))
        assertTrue(due("1020-1140:1", 19))
        assertTrue(due("1020-1140:1", 9))
    }

    @Test
    fun appliedUntilASecondRunsOutByItself() {
        assertFalse(due("1020-1140:${nowSecs + 60}", 18))
        // The day after, with nothing having run in between.
        assertTrue(due("1020-1140:${nowSecs - 60}", 17))
        assertFalse(due("1020-1140:${nowSecs - 60}", 20))
        // The clock was set back out of the time that was open.
        assertTrue(due("1020-1140:${nowSecs + 3600}", 12))
    }

    @Test
    fun runsPastMidnight() {
        // 22:00 to 06:00
        assertTrue(due("1320-360:0", 23))
        assertTrue(due("1320-360:0", 2))
        assertFalse(due("1320-360:0", 6))
        assertTrue(due("1320-360:1", 6))
    }

    @Test
    fun oneOfSeveralIsEnough() {
        assertTrue(due("1320-360:0,1020-1140:0", 18))
        assertFalse(due("1320-360:0,1020-1140:1", 18))
    }

    @Test
    fun whatCannotBeReadIsSkipped() {
        for (bad in listOf("x", "1-2", "1-2:", ":0", "a-b:c", "1020-1140:0:0", ",,", "-5-10:0")) {
            assertFalse(bad, due(bad, 0, 1))
        }
        assertTrue(due("junk,1020-1140:0", 18))
        assertFalse(due("1-2:0,".repeat(200_000), 12))
    }
}
