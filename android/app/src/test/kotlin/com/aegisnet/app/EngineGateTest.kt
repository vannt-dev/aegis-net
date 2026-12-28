package com.aegisnet.app

import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException
import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class EngineGateTest {
    private val pool = Executors.newCachedThreadPool()
    private var now = 1_000L

    @After
    fun tearDown() {
        pool.shutdownNow()
    }

    private fun realClock() = System.nanoTime() / 1_000_000

    @Test
    fun lookupsWaitUntilTheEngineIsFilled() {
        val gate = EngineGate(60_000L, ::realClock)
        gate.tunnelUp()
        val lookups = List(3) { pool.submit<Boolean> { gate.await() } }
        assertThrows(TimeoutException::class.java) { lookups[0].get(200, TimeUnit.MILLISECONDS) }

        gate.open()

        for (lookup in lookups) assertTrue(lookup.get(5, TimeUnit.SECONDS))
    }

    @Test
    fun lookupsAreAnsweredAnywayWhenTimeRunsOut() {
        val gate = EngineGate(100L, ::realClock)
        gate.tunnelUp()
        assertFalse(pool.submit<Boolean> { gate.await() }.get(5, TimeUnit.SECONDS))
    }

    @Test
    fun aFilledEngineHoldsNothing() {
        val gate = EngineGate(60_000L) { now }
        gate.open()
        gate.tunnelUp()
        assertTrue(gate.await())
    }

    @Test
    fun aRebuiltTunnelDoesNotStartTheWaitAgain() {
        val gate = EngineGate(10_000L) { now }
        gate.tunnelUp()
        now += 10_000L
        gate.tunnelUp()
        // Would block for ten seconds of a clock that stands still otherwise.
        assertFalse(pool.submit<Boolean> { gate.await() }.get(5, TimeUnit.SECONDS))
    }
}
