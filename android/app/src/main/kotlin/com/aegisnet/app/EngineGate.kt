package com.aegisnet.app

import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicLong

/**
 * Holds DNS lookups back until the engine has the user's settings and lists.
 *
 * The engine keeps its rules in memory, so a new process starts with the
 * built-in ones, and the Dart side needs a moment to put the saved ones back.
 * The tunnel can be up seconds before that. Lookups it answered meanwhile got
 * through whatever the lists say, and Android kept those answers.
 *
 * There is one gate per process and it never closes again: a tunnel that is
 * rebuilt finds the engine as it was. It also gives up [holdMs] after the
 * first tunnel came up, because no answer at all is worse than one from the
 * built-in rules.
 */
class EngineGate(private val holdMs: Long, private val clock: () -> Long) {
    private val filled = CountDownLatch(1)

    /// When to give up, on [clock]; 0 until the first tunnel is up.
    private val deadline = AtomicLong(0)

    /// The tunnel is up. Only the first call of the process counts.
    fun tunnelUp() {
        deadline.compareAndSet(0, clock() + holdMs)
    }

    /// The engine has the user's rules, or is not going to get them.
    fun open() = filled.countDown()

    /// Waits until a lookup may be answered. False when time ran out first.
    @Throws(InterruptedException::class)
    fun await(): Boolean {
        if (filled.count == 0L) return true
        val left = deadline.get() - clock()
        return left > 0 && filled.await(left, TimeUnit.MILLISECONDS)
    }
}
