package com.aegisnet.app

import android.content.Context

/**
 * Commands that automation apps (Tasker, MacroDroid, Automate) may send.
 *
 * They arrive as broadcasts to [AutomationReceiver], which only apps holding
 * [PERMISSION] can reach, and only while the user has turned on "Allow
 * automation apps" in the app. This object decides what a command may do; it
 * uses no Android types so it can be tested on its own.
 */
object Automation {
    /// Must match the permission declared in AndroidManifest.xml.
    const val PERMISSION = "com.aegisnet.app.permission.CONTROL_PROTECTION"

    const val ACTION_ON = "com.aegisnet.app.automation.PROTECTION_ON"
    const val ACTION_OFF = "com.aegisnet.app.automation.PROTECTION_OFF"
    const val ACTION_PAUSE = "com.aegisnet.app.automation.PAUSE"
    const val ACTION_STATUS = "com.aegisnet.app.automation.GET_STATUS"

    /// The reply, sent to the package named in [EXTRA_REPLY_PACKAGE].
    const val ACTION_REPLY = "com.aegisnet.app.automation.STATUS"

    const val EXTRA_MINUTES = "minutes"
    const val EXTRA_REPLY_PACKAGE = "reply_package"

    // What every reply carries.
    const val EXTRA_COMMAND = "command"
    const val EXTRA_RESULT = "result"
    const val EXTRA_ERROR = "error"
    const val EXTRA_RUNNING = "running"
    const val EXTRA_PROTECTED = "protected"
    const val EXTRA_PAUSED = "paused"
    const val EXTRA_PAUSED_UNTIL = "paused_until"
    const val EXTRA_NETWORK_LEFT_OUT = "network_left_out"
    const val EXTRA_LAST_ERROR = "last_error"

    const val RESULT_OK = "ok"
    const val RESULT_ERROR = "error"

    // Stable error codes, listed in the app's automation reference.
    const val ERROR_DISABLED = "automation_disabled"
    const val ERROR_UNKNOWN_ACTION = "unknown_action"
    const val ERROR_MISSING_MINUTES = "missing_minutes"
    const val ERROR_INVALID_MINUTES = "invalid_minutes"
    const val ERROR_MINUTES_OUT_OF_RANGE = "minutes_out_of_range"
    const val ERROR_CONSENT_MISSING = "vpn_consent_missing"
    const val ERROR_NOT_RUNNING = "not_running"
    const val ERROR_APP_LOCKED = "app_locked"
    const val ERROR_START_REFUSED = "start_refused"

    const val MIN_PAUSE_MINUTES = 1L

    /// The longest pause the app itself offers.
    const val MAX_PAUSE_MINUTES = 60L

    enum class Command { ON, OFF, PAUSE, STATUS }

    sealed class Decision {
        data class Run(val command: Command, val pauseMinutes: Long = 0L) : Decision()
        data class Refuse(val error: String) : Decision()
    }

    /// What the decision depends on. Consent is only looked up for a command
    /// that needs it.
    data class State(
        val allowed: Boolean,
        val tunnelUp: Boolean,
        val appLocked: Boolean,
        val consentGranted: () -> Boolean,
    )

    fun decide(action: String?, minutes: Any?, state: State): Decision {
        // Nothing at all, not even the status, while the user has not allowed it.
        if (!state.allowed) return Decision.Refuse(ERROR_DISABLED)
        return when (action) {
            ACTION_STATUS -> Decision.Run(Command.STATUS)
            ACTION_ON -> if (state.consentGranted()) {
                Decision.Run(Command.ON)
            } else {
                Decision.Refuse(ERROR_CONSENT_MISSING)
            }
            // The app lock asks for the PIN before protection is weakened;
            // an automation app cannot give it, like the tile and the widget.
            ACTION_OFF -> if (state.appLocked) {
                Decision.Refuse(ERROR_APP_LOCKED)
            } else {
                Decision.Run(Command.OFF)
            }
            ACTION_PAUSE -> decidePause(minutes, state)
            else -> Decision.Refuse(ERROR_UNKNOWN_ACTION)
        }
    }

    private fun decidePause(minutes: Any?, state: State): Decision {
        if (minutes == null) return Decision.Refuse(ERROR_MISSING_MINUTES)
        val value = wholeNumber(minutes) ?: return Decision.Refuse(ERROR_INVALID_MINUTES)
        if (value !in MIN_PAUSE_MINUTES..MAX_PAUSE_MINUTES) {
            return Decision.Refuse(ERROR_MINUTES_OUT_OF_RANGE)
        }
        if (state.appLocked) return Decision.Refuse(ERROR_APP_LOCKED)
        if (!state.tunnelUp) return Decision.Refuse(ERROR_NOT_RUNNING)
        return Decision.Run(Command.PAUSE, value)
    }

    /// Automation apps type extras differently: Tasker sends a number as an
    /// int, others as text.
    private fun wholeNumber(value: Any): Long? = when (value) {
        is Int -> value.toLong()
        is Long -> value
        is Short -> value.toLong()
        is String -> value.trim().toLongOrNull()
        else -> null
    }

    /// The state every reply reports.
    fun status(
        tunnelUp: Boolean,
        pausedUntilMs: Long,
        networkIdle: Boolean,
        lastError: String?,
        nowMs: Long,
    ): Map<String, Any?> {
        val paused = tunnelUp && PauseWindow.isActive(pausedUntilMs, nowMs)
        return mapOf(
            EXTRA_RUNNING to tunnelUp,
            EXTRA_PAUSED to paused,
            EXTRA_PAUSED_UNTIL to if (paused) pausedUntilMs else 0L,
            EXTRA_NETWORK_LEFT_OUT to (tunnelUp && networkIdle),
            EXTRA_PROTECTED to (tunnelUp && !paused && !networkIdle),
            EXTRA_LAST_ERROR to lastError,
        )
    }

    /// The in-app switch "Allow automation apps". The Dart side keeps its
    /// settings in this file with keys prefixed "flutter."; off unless set.
    fun isAllowed(context: Context): Boolean =
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getBoolean("flutter.automation_allowed", false)
}
