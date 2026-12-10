package com.aegisnet.app

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.util.Log

/**
 * Takes commands from automation apps (Tasker, MacroDroid, Automate).
 *
 * Exported so any app can send to it; [Automation.decide] takes a command only
 * while "Allow automation apps" is on and only from an app on the user's list.
 * Every command is answered: as the result of an ordered broadcast, and as an
 * [Automation.ACTION_REPLY] broadcast to the package named in
 * [Automation.EXTRA_REPLY_PACKAGE] when that app is on the list.
 */
class AutomationReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "AegisAutomation"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        val allowedApps = Automation.allowedApps(app)
        val sender = Automation.Sender(
            identified = identifiedSender(app),
            claimed = intent.getStringExtra(Automation.EXTRA_SENDER),
        )
        val state = Automation.State(
            allowed = Automation.isAllowed(app),
            allowedApps = allowedApps,
            sender = sender,
            tunnelUp = AegisVpnService.isTunnelUp,
            appLocked = AppLock.isOn(app),
            consentGranted = { consentGranted(app) },
        )
        @Suppress("DEPRECATION")
        val minutes = intent.extras?.get(Automation.EXTRA_MINUTES)
        val error = when (val decision = Automation.decide(intent.action, minutes, state)) {
            is Automation.Decision.Refuse -> decision.error
            is Automation.Decision.Run -> run(app, decision)
        }
        reply(app, intent, error, Automation.mayReadStatus(state), allowedApps, sender)
    }

    /// The packages Android says sent this broadcast. Only Android 14 and later
    /// tell, and only when the sender chose to share it; empty otherwise.
    private fun identifiedSender(context: Context): List<String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return emptyList()
        sentFromPackage?.let { return listOf(it) }
        val uid = sentFromUid
        if (uid < 0) return emptyList()
        return context.packageManager.getPackagesForUid(uid)?.toList().orEmpty()
    }

    /// Consent is given once, from the app; a broadcast cannot ask for it.
    /// Some vendor builds throw here instead of returning an intent.
    private fun consentGranted(context: Context): Boolean = try {
        VpnService.prepare(context) == null
    } catch (e: Exception) {
        Log.w(TAG, "VpnService.prepare() failed", e)
        false
    }

    /// Carry out a command that was allowed. Returns an error code, or null.
    private fun run(context: Context, decision: Automation.Decision.Run): String? =
        when (decision.command) {
            Automation.Command.STATUS -> null
            Automation.Command.ON -> {
                val paused = PauseWindow.isActive(
                    AegisVpnService.pausedUntilMs, System.currentTimeMillis(),
                )
                // Already filtering: starting again would only rebuild the tunnel.
                if (AegisVpnService.isTunnelUp && !paused) {
                    null
                } else {
                    send(context, service(context, AegisVpnService.ACTION_START), foreground = true)
                }
            }
            Automation.Command.OFF -> if (!AegisVpnService.isTunnelUp) {
                null
            } else {
                send(context, service(context, AegisVpnService.ACTION_STOP), foreground = false)
            }
            Automation.Command.PAUSE -> send(
                context,
                service(context, AegisVpnService.ACTION_PAUSE)
                    .putExtra(AegisVpnService.EXTRA_PAUSE_FOR_MS, decision.pauseMinutes * 60_000L),
                foreground = false,
            )
        }

    /// Marked like the notification's and the widget's buttons, so the
    /// service itself also refuses to weaken protection while the app lock
    /// is on.
    private fun service(context: Context, action: String): Intent =
        Intent(context, AegisVpnService::class.java)
            .setAction(action)
            .putExtra(AegisVpnService.EXTRA_FROM_SHORTCUT, true)

    /// Android may refuse to start a service from the background; that is an
    /// answer for the caller, not a crash.
    private fun send(context: Context, intent: Intent, foreground: Boolean): String? = try {
        if (foreground && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent)
        } else {
            context.startService(intent)
        }
        null
    } catch (e: IllegalStateException) {
        // ForegroundServiceStartNotAllowedException extends this on API 31+.
        Log.w(TAG, "Background start refused for ${intent.action}", e)
        Automation.ERROR_START_REFUSED
    } catch (e: SecurityException) {
        Log.w(TAG, "Not allowed to start the tunnel service", e)
        Automation.ERROR_START_REFUSED
    }

    private fun reply(
        context: Context,
        request: Intent,
        error: String?,
        withStatus: Boolean,
        allowedApps: Set<String>,
        sender: Automation.Sender,
    ) {
        val extras = Bundle().apply {
            putString(Automation.EXTRA_COMMAND, request.action)
            putString(
                Automation.EXTRA_RESULT,
                if (error == null) Automation.RESULT_OK else Automation.RESULT_ERROR,
            )
            if (error != null) putString(Automation.EXTRA_ERROR, error)
            // Protection's state only for an allowed app Android identified.
            if (withStatus) {
                val status = Automation.status(
                    tunnelUp = AegisVpnService.isTunnelUp,
                    pausedUntilMs = AegisVpnService.pausedUntilMs,
                    networkIdle = AegisVpnService.networkIdle,
                    lastError = AegisVpnService.lastError,
                    nowMs = System.currentTimeMillis(),
                )
                for ((key, value) in status) {
                    when (value) {
                        is Boolean -> putBoolean(key, value)
                        is Long -> putLong(key, value)
                        is String -> putString(key, value)
                    }
                }
            }
        }

        // The same answer in the log, for someone setting up a task to read.
        Log.i(
            TAG,
            "${request.action} from ${sender.identified.ifEmpty { listOf("unidentified") }}" +
                " (sender extra: ${sender.claimed}) -> ${error ?: Automation.RESULT_OK} $extras",
        )

        if (isOrderedBroadcast) {
            setResult(
                if (error == null) Activity.RESULT_OK else Activity.RESULT_CANCELED,
                error ?: Automation.RESULT_OK,
                extras,
            )
        }

        // Only to an app on the list, so no other app learns anything this way.
        val replyTo = request.getStringExtra(Automation.EXTRA_REPLY_PACKAGE)?.trim()
        if (!replyTo.isNullOrEmpty() && replyTo in allowedApps) {
            try {
                context.sendBroadcast(
                    Intent(Automation.ACTION_REPLY).setPackage(replyTo).putExtras(extras),
                )
            } catch (e: Exception) {
                Log.w(TAG, "Could not send the reply", e)
            }
        }
    }
}
