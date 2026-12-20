package com.aegisnet.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.provider.Settings
import android.util.Log

/**
 * Turns protection back on after an update of the app.
 *
 * Installing an update kills the process, and the system does not start the
 * tunnel again unless Always-on VPN is set, so protection stayed off until
 * the user noticed.
 */
class UpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val app = context.applicationContext
        if (!UpdateRestore.wasProtecting(app)) return
        try {
            // Consent can only be asked for by the app's screen.
            if (VpnService.prepare(app) != null) return
            // An app that was just updated may start a foreground service.
            val start = Intent(app, AegisVpnService::class.java)
                .setAction(AegisVpnService.ACTION_RESTORE)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                app.startForegroundService(start)
            } else {
                app.startService(start)
            }
            Log.i(TAG, "Updated; turning protection back on")
        } catch (e: Exception) {
            // Some vendor builds throw from prepare() or refuse the start.
            Log.w(TAG, "Could not turn protection back on after the update", e)
        }
    }

    private companion object {
        const val TAG = "AegisUpdate"
    }
}

/// Remembers that the tunnel is up, for [UpdateReceiver].
///
/// What is kept is the boot the tunnel was up in. After a reboot protection is
/// off until somebody turns it on, and an update must not change that.
object UpdateRestore {
    private const val PREFS_NAME = "aegis_update_restore"
    private const val KEY_BOOT = "protecting_in_boot"

    fun remember(context: Context, protecting: Boolean) {
        val edit = prefs(context).edit()
        if (protecting) edit.putInt(KEY_BOOT, bootCount(context)) else edit.remove(KEY_BOOT)
        edit.apply()
    }

    fun wasProtecting(context: Context): Boolean {
        val prefs = prefs(context)
        val saved = if (prefs.contains(KEY_BOOT)) prefs.getInt(KEY_BOOT, 0) else null
        return sameBoot(saved, bootCount(context))
    }

    fun sameBoot(saved: Int?, current: Int): Boolean = saved != null && saved == current

    private fun bootCount(context: Context): Int =
        Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, -1)

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
