package com.aegisnet.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.database.ContentObserver
import android.graphics.drawable.Icon
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.VpnService
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import android.system.Os
import android.system.OsConstants
import android.system.StructPollfd
import android.util.Log
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.InetSocketAddress
import java.util.TimeZone
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicLong

class AegisVpnService : VpnService(), Runnable {

    companion object {
        const val ACTION_START = "com.aegisnet.app.START"
        const val ACTION_STOP = "com.aegisnet.app.STOP"
        const val ACTION_PAUSE = "com.aegisnet.app.PAUSE"
        const val ACTION_RESUME = "com.aegisnet.app.RESUME"

        /// Bring protection back as it was before an update of the app.
        const val ACTION_RESTORE = "com.aegisnet.app.RESTORE"

        /// Post the notification and the widget again, for a change made in
        /// the app that they show (the app lock being turned on or off).
        const val ACTION_REFRESH = "com.aegisnet.app.REFRESH"

        /// The networks protection applies on changed in the app, or the app
        /// came to the front and may now read the Wi-Fi name; see [NetworkRule].
        const val ACTION_NETWORK_RULE = "com.aegisnet.app.NETWORK_RULE"

        /// A button on a new-app notification: give [EXTRA_PACKAGE] the
        /// choice in [EXTRA_CHOICE]; see [NewAppPolicy].
        const val ACTION_NEW_APP_CHOICE = "com.aegisnet.app.NEW_APP_CHOICE"
        const val EXTRA_PACKAGE = "package"
        const val EXTRA_CHOICE = "choice"
        const val EXTRA_PAUSED_UNTIL = "pausedUntil"

        /// A pause given as a length, for a button whose intent is built long
        /// before it is tapped; see [PauseWindow.endAfter].
        const val EXTRA_PAUSE_FOR_MS = "pauseForMs"

        /// Set on what the notification and the widget send. They cannot ask
        /// for the app lock's PIN, so with the lock on they may not weaken
        /// protection, even through a button posted before the lock was set.
        const val EXTRA_FROM_SHORTCUT = "fromShortcut"
        private const val TAG = "AegisVpnService"
        const val UNKNOWN_UID = -1

        private const val CHANNEL_ID = "aegis_vpn_status"
        private const val NOTIFICATION_ID = 0xA3

        /// One notification per new app, told apart by its package as the tag.
        private const val NEW_APP_CHANNEL_ID = "aegis_new_apps"
        private const val NEW_APP_NOTIFICATION_ID = 0xA4

        private const val PREFS_NAME = "aegis_vpn_service"
        private const val KEY_BYPASS_APPS = "bypass_apps"
        private const val KEY_INTERCEPT = "intercept_hardcoded_dns"
        private const val KEY_PAUSED_UNTIL = "paused_until"
        const val EXTRA_INTERCEPT = "interceptHardcodedDns"

        /// ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE (API 34). Spelled as
        /// a literal so the module still compiles against an older compileSdk.
        private const val FGS_TYPE_SPECIAL_USE = 1 shl 30

        // Virtual DNS servers the OS sends queries to; only these addresses are
        // routed into the TUN.
        //
        // The v6 address is a ULA and has to be a valid IPv6 literal: every
        // group is hexadecimal, so a mnemonic like "aegis" does not parse and
        // Builder.addAddress throws before the tunnel is ever established.
        private const val TUN_DNS_SERVER = "10.0.0.3"
        private const val TUN_DNS_SERVER_V6 = "fd00:aeed::3"
        private const val TUN_ADDRESS_V6 = "fd00:aeed::2"

        /// Concurrent upstream lookups allowed before queries start queueing.
        private const val WORKER_THREADS = 8

        /// Queries waiting for a free worker. Deep enough to absorb the burst an
        /// app launch produces, shallow enough that a dead upstream is noticed
        /// rather than silently buffering for minutes.
        private const val WORKER_QUEUE_DEPTH = 256

        /// How long the reader waits for a packet before it looks again whether
        /// its tunnel is still the one in use.
        private const val READ_WAIT_MS = 500

        /// How long lookups wait for the user's lists after a start (see
        /// [EngineGate]). Android asks again after 5 s and gives a name up
        /// after about 20, so a lookup held this long is late, not lost.
        private const val ENGINE_WAIT_MS = 10_000L

        /// Opened by the Dart side, with a screen or without one.
        val engineGate = EngineGate(ENGINE_WAIT_MS) { SystemClock.elapsedRealtime() }

        /// Queries dropped because every worker was busy and the queue was full.
        /// Surfaced through diagnostics: a growing number means the upstream is
        /// too slow for the load, which is invisible from the UI otherwise.
        val droppedUnderLoad = AtomicLong(0)

        // Reasons handed back to Dart. Kept as stable codes so the UI can give
        // vendor-specific advice instead of a generic "failed".
        const val ERROR_ESTABLISH_NULL = "tunnel_not_established"
        const val ERROR_ESTABLISH_DENIED = "tunnel_permission_denied"

        /// True when libaegis_core.so (the Rust DNS engine) is present. Built
        /// per-ABI via cargo-ndk; absent in UI-only builds. Loading must never
        /// crash the service, mirroring the graceful fallback on the Dart side.
        @Volatile
        var nativeAvailable: Boolean = false
            private set

        /// True only while a TUN interface is actually established. The old code
        /// reported success the moment startService() was called, so a tunnel
        /// the system silently refused still showed as "protected".
        @Volatile
        var isTunnelUp: Boolean = false
            private set

        /// True while the running tunnel does not filter because the network
        /// in use is one the user left out; see [NetworkRule].
        @Volatile
        var networkIdle: Boolean = false
            private set

        /// How long the network has to stay as it is before the tunnel is
        /// rebuilt for it. Switching networks reports several changes in a
        /// row, and each rebuild drops the lookups in flight.
        private const val NETWORK_SETTLE_MS = 1_500L

        /// When the running pause of protection ends (wall-clock ms), or 0.
        @Volatile
        var pausedUntilMs: Long = 0L
            private set

        /// Why the last start attempt failed, or null after a successful one.
        @Volatile
        var lastError: String? = null
            private set

        /// Set by MainActivity for the duration of one start attempt. Invoked
        /// with the outcome of `establish()` — the thing the caller actually
        /// wants to know.
        @Volatile
        var startListener: ((Boolean, String?) -> Unit)? = null

        /// Set by MainActivity while its screen is alive. Called on the main
        /// thread whenever the tunnel comes up, goes down, or starts or ends
        /// a pause, so the screen follows a change made from the notification
        /// or the widget instead of showing what it last did itself.
        @Volatile
        var stateListener: (() -> Unit)? = null

        /// Set by MainActivity while its screen is alive. Called on the main
        /// thread when a new app was given a choice here, for Dart to take it
        /// into its lists of left-out and blocked apps.
        @Volatile
        var choicesListener: (() -> Unit)? = null

        /// Tell everything that shows the tunnel's state that it changed.
        fun publishState(context: Context) {
            AegisTileService.requestTileRefresh(context)
            AegisWidget.refresh(context)
            try {
                stateListener?.invoke()
            } catch (e: Exception) {
                Log.w(TAG, "State listener failed", e)
            }
        }

        fun publishStartResult(started: Boolean, error: String?) {
            isTunnelUp = started
            lastError = error
            val listener = startListener
            startListener = null
            listener?.invoke(started, error)
        }

        /// Where the per-day history is kept. The screen asks for the same
        /// path so it can show the history while the tunnel is off.
        fun historyFile(context: Context): File = File(context.filesDir, "daily_history.json")

        /// Local offset from UTC right now, which decides where a day starts.
        fun utcOffsetSeconds(): Int =
            TimeZone.getDefault().getOffset(System.currentTimeMillis()) / 1000

        /// How often the running tunnel writes the history out. A process
        /// killed without warning loses at most this much.
        private const val HISTORY_FLUSH_MS = 60_000L

        fun markTunnelDown(error: String? = null) {
            isTunnelUp = false
            networkIdle = false
            if (error != null) lastError = error
        }

        init {
            nativeAvailable = try {
                System.loadLibrary("aegis_core")
                true
            } catch (e: UnsatisfiedLinkError) {
                Log.w(TAG, "libaegis_core.so not bundled; DNS filtering disabled", e)
                false
            }
        }
    }

    /// Filters a raw packet read from the TUN interface. Returns a DNS reply
    /// packet to write back, or an empty array when there is nothing to
    /// inject. `uid` is the app that sent the query, or -1 when unknown; it
    /// only feeds the per-app statistics.
    private external fun nativeProcessPacket(packet: ByteArray, uid: Int): ByteArray

    /// Per-day history, kept by the engine in [historyFile]. Absent from an
    /// engine older than this app (a build from the public repository uses
    /// the last release's), so every call is guarded.
    private external fun nativeHistoryOpen(path: String, utcOffsetSeconds: Int): Int
    private external fun nativeHistoryFlush(utcOffsetSeconds: Int): Int

    private val historyHandler = Handler(Looper.getMainLooper())
    private val historyFlusher = object : Runnable {
        override fun run() {
            flushHistory()
            checkTimeWindows()
            if (isRunning) historyHandler.postDelayed(this, HISTORY_FLUSH_MS)
        }
    }

    private fun openHistory() {
        if (!nativeAvailable) return
        try {
            val status = nativeHistoryOpen(historyFile(this).absolutePath, utcOffsetSeconds())
            if (status != 0) Log.w(TAG, "History file could not be read ($status)")
        } catch (e: UnsatisfiedLinkError) {
            Log.w(TAG, "Engine has no daily history", e)
        }
        historyHandler.removeCallbacks(historyFlusher)
        historyHandler.postDelayed(historyFlusher, HISTORY_FLUSH_MS)
    }

    private fun flushHistory() {
        if (!nativeAvailable) return
        try {
            val status = nativeHistoryFlush(utcOffsetSeconds())
            if (status != 0) Log.w(TAG, "History could not be written ($status)")
        } catch (e: UnsatisfiedLinkError) {
            // Engine without daily history; nothing to write.
        }
    }

    private var triedWindows: String? = null
    private var triedWindowsAt = 0L

    /// Has Dart apply the rules that start or end at a time of day, when one
    /// is due and the app's screen is not there to do it.
    private fun checkTimeWindows() {
        if (!isRunning || HeadlessRestore.uiEngineAlive) return
        val windows = TimeWindows.load(this)
        if (!TimeWindows.isDueNow(windows)) return
        val now = SystemClock.elapsedRealtime()
        if (windows == triedWindows && now - triedWindowsAt < TimeWindows.RETRY_MS) return
        triedWindows = windows
        triedWindowsAt = now
        HeadlessRestore.followClock(this)
    }

    private val connectivity by lazy { getSystemService(ConnectivityManager::class.java) }

    @Volatile private var vpnInterface: ParcelFileDescriptor? = null
    private var vpnThread: Thread? = null
    @Volatile private var isRunning = false

    /// What the running tunnel was built for; see [privateDnsObserver].
    private var builtForStrictPrivateDns = false

    /// True while the running tunnel was built to let DNS through unfiltered
    /// for a pause; see [checkPause].
    private var builtPaused = false

    private val pauseChecker = Runnable { checkPause() }

    /// Whether the network in use let the running tunnel filter; see
    /// [NetworkRule].
    private var builtNetworkFilter = true
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var watchedRule: NetworkRule.Settings? = null
    private val networkChecker = Runnable { checkNetwork() }

    /// The last Wi-Fi name read and the connection it was read on. Android
    /// hides the name from an app in the background unless it may use
    /// location all the time; one read while the app was open then still
    /// counts for as long as that connection lasts.
    private var namedNetwork: Network? = null
    private var namedSsid: String? = null

    private val wifiManager by lazy {
        try {
            applicationContext.getSystemService(WifiManager::class.java)
        } catch (e: Exception) {
            null
        }
    }

    /// The tunnel is built differently under strict Private DNS, and the mode
    /// can change while it is up. Left alone, switching to a fixed provider
    /// cut DNS off for the whole device until protection was toggled, and
    /// switching back left the tunnel filtering nothing.
    private val privateDnsObserver = object : ContentObserver(Handler(Looper.getMainLooper())) {
        override fun onChange(selfChange: Boolean) {
            if (!isRunning || strictPrivateDns() == builtForStrictPrivateDns) return
            Log.i(TAG, "Private DNS mode changed; rebuilding the tunnel")
            closeTunnel()
            startVpn(loadBypassApps(), loadIntercept())
        }
    }

    /// Installs while the service runs. Android 8+ no longer delivers this
    /// broadcast to a receiver in the manifest, and from Android 11 it only
    /// arrives for apps this one may see: those with a launcher icon.
    private val packageReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action != Intent.ACTION_PACKAGE_ADDED) return
            val pkg = intent.data?.schemeSpecificPart ?: return
            onPackageInstalled(pkg, intent.getBooleanExtra(Intent.EXTRA_REPLACING, false))
        }
    }
    private var packageReceiverOn = false

    override fun onCreate() {
        super.onCreate()
        try {
            contentResolver.registerContentObserver(
                Settings.Global.getUriFor("private_dns_mode"), false, privateDnsObserver,
            )
        } catch (e: Exception) {
            Log.w(TAG, "Cannot watch the Private DNS mode", e)
        }
        try {
            val filter = IntentFilter(Intent.ACTION_PACKAGE_ADDED).apply {
                addDataScheme("package")
            }
            if (Build.VERSION.SDK_INT >= 33) {
                registerReceiver(packageReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(packageReceiver, filter)
            }
            packageReceiverOn = true
        } catch (e: Exception) {
            Log.w(TAG, "Cannot watch for new apps", e)
        }
    }

    /// Filtering runs here instead of on the reader thread. Sized for the work:
    /// blocked and cached answers return in microseconds and never occupy a
    /// worker for long, so this only has to cover concurrent cache misses, each
    /// bounded by the engine's 2.5s DoH timeout.
    private var workers: ThreadPoolExecutor? = null
    private val tunWriteLock = Any()

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // START_STICKY redelivers a NULL intent after the system restarts a
        // killed service, which on MIUI is a routine event rather than an edge
        // case. Falling through the `when` left the process alive with no
        // notification and no tunnel: a zombie that reports "protected" to
        // nobody and, on Android 12, risks being killed again for never
        // calling startForeground() after a startForegroundService() start.
        //
        // Rebuild the tunnel instead, using the bypass list the last start
        // used, since the intent that carried it is gone.
        if (intent == null) {
            Log.i(TAG, "Restarted by the system; rebuilding the tunnel")
            enterForeground()
            startVpn(loadBypassApps(), loadIntercept())
            HeadlessRestore.startIfNoUi(this)
            return START_STICKY
        }

        when (intent.action) {
            // Always-on VPN (at boot, or switched on in Settings) starts the
            // service with this action and nothing else. It used to fall into
            // the "unknown action" branch, so Always-on built no tunnel at
            // all, and with "Block connections without VPN" the phone had no
            // network until the app was opened. Same settings as a restart.
            // An update of the app wants the same, a running pause included.
            VpnService.SERVICE_INTERFACE, ACTION_RESTORE -> {
                Log.i(TAG, "Started by ${intent.action}")
                enterForeground()
                startVpn(loadBypassApps(), loadIntercept())
                HeadlessRestore.startIfNoUi(this)
            }
            ACTION_START -> {
                // Turning protection on ends any pause, including one left
                // behind by a process that was force-stopped mid-pause.
                val wasPaused = isRunning && builtPaused
                savePausedUntil(0L)
                // Go foreground BEFORE building the tunnel. Android 12 kills a
                // service that has not posted its notification within 5s of
                // startForegroundService(), and MIUI reaps plain background
                // services within seconds of the user leaving the app — which
                // is why the tunnel kept dying on Xiaomi devices.
                enterForeground()
                // The Quick Settings tile sends neither setting; keep the ones
                // the app saved instead of wiping the split-tunnel list.
                val bypassApps = if (intent.hasExtra("bypassApps")) {
                    // Dart may not have taken a new app's choice yet.
                    NewAppPolicy.withChoices(
                        intent.getStringArrayListExtra("bypassApps") ?: arrayListOf(),
                        NewAppStore.waiting(this),
                    )
                } else {
                    loadBypassApps()
                }
                saveBypassApps(bypassApps)
                val intercept = if (intent.hasExtra(EXTRA_INTERCEPT)) {
                    intent.getBooleanExtra(EXTRA_INTERCEPT, true)
                } else {
                    loadIntercept()
                }
                saveIntercept(intercept)
                if (wasPaused) {
                    flushHistory()
                    closeTunnel()
                }
                startVpn(bypassApps, intercept)
                // The Quick Settings tile starts this way with the app closed.
                HeadlessRestore.startIfNoUi(this)
            }
            ACTION_STOP -> {
                if (lockedShortcut(intent)) return START_STICKY
                UpdateRestore.remember(this, false)
                stopVpn()
            }
            ACTION_PAUSE -> {
                if (lockedShortcut(intent)) return START_STICKY
                val until = if (intent.hasExtra(EXTRA_PAUSE_FOR_MS)) {
                    PauseWindow.endAfter(
                        intent.getLongExtra(EXTRA_PAUSE_FOR_MS, 0L),
                        System.currentTimeMillis(),
                    )
                } else {
                    intent.getLongExtra(EXTRA_PAUSED_UNTIL, 0L)
                }
                pause(until)
            }
            ACTION_REFRESH -> {
                publishState(this)
                // Only meant for a running tunnel; never leave a bare service.
                if (isRunning) enterForeground() else stopSelf()
            }
            ACTION_NETWORK_RULE -> {
                if (isRunning) {
                    watchNetwork(force = true)
                    historyHandler.removeCallbacks(networkChecker)
                    checkNetwork()
                } else {
                    stopSelf()
                }
            }
            ACTION_RESUME -> {
                // The app holds back settings changed during a pause and
                // sends them here.
                var changed = builtPaused
                if (intent.hasExtra("bypassApps")) {
                    val apps = NewAppPolicy.withChoices(
                        intent.getStringArrayListExtra("bypassApps") ?: arrayListOf(),
                        NewAppStore.waiting(this),
                    )
                    if (apps.toSet() != loadBypassApps().toSet()) changed = true
                    saveBypassApps(apps)
                }
                if (intent.hasExtra(EXTRA_INTERCEPT)) {
                    val intercept = intent.getBooleanExtra(EXTRA_INTERCEPT, true)
                    if (intercept != loadIntercept()) changed = true
                    saveIntercept(intercept)
                }
                savePausedUntil(0L)
                // The pause may have ended here already; no rebuild for nothing.
                if (changed) rebuildTunnel() else publishState(this)
                // A widget drawn before the tunnel went away can still send
                // this; it must not leave a service with no tunnel behind.
                if (!isRunning) stopSelf()
            }
            ACTION_NEW_APP_CHOICE -> {
                val pkg = intent.getStringExtra(EXTRA_PACKAGE)
                val choice = intent.getStringExtra(EXTRA_CHOICE)
                if (pkg != null && choice != null) chooseFromNotice(pkg, choice)
                // Only meant for a running tunnel; never leave a bare service.
                if (isRunning) enterForeground() else stopSelf()
            }
            else -> Log.w(TAG, "Ignoring unknown action ${intent.action}")
        }
        return START_STICKY
    }

    private fun perAppSupported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    private fun flutterPrefs() =
        getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    /// The choice [pkg] has now, or null when it is filtered like any app.
    private fun currentChoice(pkg: String): String? = NewAppPolicy.choiceOf(
        pkg,
        NewAppPolicy.parseChoices(flutterPrefs().getString(NewAppPolicy.PREF_CHOICES, null)),
        loadBypassApps().toSet(),
        NewAppStore.waiting(this),
    )

    /// An app was installed (or updated, which changes nothing).
    private fun onPackageInstalled(pkg: String, replacing: Boolean) {
        val prefs = flutterPrefs()
        val existing = currentChoice(pkg)
        when (NewAppPolicy.reapplyFor(pkg, packageName, replacing, existing)) {
            // The VPN left out the old UID; a paused tunnel is rebuilt anyway.
            NewAppPolicy.EXCLUDE -> if (!builtPaused) rebuildTunnel()
            NewAppPolicy.BLOCK -> handBlockingToDart()
        }
        val plan = NewAppPolicy.planFor(
            pkg,
            packageName,
            replacing,
            existing,
            NewAppPolicy.parse(prefs.getString(NewAppPolicy.PREF_POLICY, null), perAppSupported()),
            prefs.getBoolean(NewAppPolicy.PREF_NOTIFY, false),
        ) ?: return
        Log.i(TAG, "New app $pkg: ${plan.choice}")
        if (plan.record) applyChoice(pkg, NewAppPolicy.FILTER, plan.choice)
        if (plan.notify) postNewAppNotice(pkg, plan.choice)
    }

    /// A button on the notification. With the app lock on it may not weaken
    /// protection; the notification is then posted again as it was.
    private fun chooseFromNotice(pkg: String, choice: String) {
        val current = currentChoice(pkg) ?: NewAppPolicy.FILTER
        if (NewAppPolicy.accepts(current, choice, AppLock.isOn(this), perAppSupported())) {
            applyChoice(pkg, current, choice)
            postNewAppNotice(pkg, choice)
        } else {
            Log.i(TAG, "Not changing $pkg from $current to $choice")
            postNewAppNotice(pkg, current)
        }
    }

    /// Give [pkg] the [choice]: kept for Dart, applied to the tunnel's
    /// exclusions at once, and to blocking as soon as Dart has taken it.
    private fun applyChoice(pkg: String, before: String, choice: String) {
        NewAppStore.put(this, pkg, choice)
        val bypass = loadBypassApps()
        val next = NewAppPolicy.withChoices(bypass, mapOf(pkg to choice))
        if (next.toSet() != bypass.toSet()) {
            saveBypassApps(next)
            // A paused tunnel is rebuilt with the saved list when it resumes.
            if (!builtPaused) rebuildTunnel()
        }
        if (HeadlessRestore.uiEngineAlive) {
            notifyChoicesListener()
        } else if (before == NewAppPolicy.BLOCK || choice == NewAppPolicy.BLOCK) {
            handBlockingToDart()
        }
    }

    private fun notifyChoicesListener() {
        try {
            choicesListener?.invoke()
        } catch (e: Exception) {
            Log.w(TAG, "Choices listener failed", e)
        }
    }

    /// Only Dart hands blocked apps to the engine, looking their UIDs up
    /// again as it does: the app's screen when it is up, otherwise the
    /// restore, which takes any waiting choice on the way.
    private fun handBlockingToDart() {
        if (HeadlessRestore.uiEngineAlive) {
            notifyChoicesListener()
        } else if (isRunning) {
            HeadlessRestore.startIfNoUi(this)
        }
    }

    private fun appLabel(pkg: String): String = try {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
    } catch (e: Exception) {
        pkg
    }

    /// Tell the user what [pkg] got, with buttons for the other choices.
    private fun postNewAppNotice(pkg: String, choice: String) {
        val manager = getSystemService(NotificationManager::class.java) ?: return
        val prefs = flutterPrefs()
        val texts = NewAppPolicy.texts { key ->
            prefs.getString(NewAppPolicy.PREF_TEXT_PREFIX + key, null)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    NEW_APP_CHANNEL_ID,
                    texts.channel,
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
        }
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) flags = flags or PendingIntent.FLAG_IMMUTABLE
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NEW_APP_CHANNEL_ID)
        } else {
            Notification.Builder(this)
        }
        builder
            .setContentTitle(texts.title(appLabel(pkg)))
            .setContentText(texts.state(choice))
            .setSmallIcon(R.drawable.ic_stat_aegis)
            .setAutoCancel(true)
        packageManager.getLaunchIntentForPackage(packageName)?.let {
            builder.setContentIntent(PendingIntent.getActivity(this, 0, it, flags))
        }
        val actions = NewAppPolicy.actionsFor(choice, AppLock.isOn(this), perAppSupported())
        for (next in actions) {
            val intent = serviceIntent(ACTION_NEW_APP_CHOICE)
                .putExtra(EXTRA_PACKAGE, pkg)
                .putExtra(EXTRA_CHOICE, next)
            // One request code per package and choice: PendingIntents that
            // differ only in their extras are the same to the system.
            val pending = PendingIntent.getService(this, "$pkg/$next".hashCode(), intent, flags)
            builder.addAction(
                Notification.Action.Builder(
                    Icon.createWithResource(this, R.drawable.ic_stat_aegis),
                    texts.action(next),
                    pending,
                ).build(),
            )
        }
        try {
            manager.notify(pkg, NEW_APP_NOTIFICATION_ID, builder.build())
        } catch (e: Exception) {
            Log.w(TAG, "Cannot post the new-app notification", e)
        }
    }

    /// True for a button on the notification or the widget that would turn
    /// protection off or pause it while the app lock is on. It is ignored, and
    /// both are posted again without it.
    private fun lockedShortcut(intent: Intent): Boolean {
        if (!intent.getBooleanExtra(EXTRA_FROM_SHORTCUT, false) || !AppLock.isOn(this)) {
            return false
        }
        Log.i(TAG, "App lock is on; ignoring ${intent.action} from a shortcut")
        publishState(this)
        if (isRunning) enterForeground() else stopSelf()
        return true
    }

    /// Split-tunnel exclusions, remembered across a restart.
    ///
    /// A static would be lost with the process, and MIUI kills the process, not
    /// just the service — the sticky restart would then rebuild the tunnel with
    /// no exclusions at all and quietly route the user's banking and messaging
    /// apps through it.
    private fun saveBypassApps(apps: List<String>) {
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putStringSet(KEY_BYPASS_APPS, apps.toSet())
            .apply()
    }

    private fun loadBypassApps(): ArrayList<String> {
        val saved = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getStringSet(KEY_BYPASS_APPS, emptySet())
            .orEmpty()
        return ArrayList(saved)
    }

    /// The bypass-interception switch, kept for the same reason as the
    /// exclusions: a sticky restart must rebuild the same tunnel.
    private fun saveIntercept(enabled: Boolean) {
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_INTERCEPT, enabled)
            .apply()
    }

    private fun loadIntercept(): Boolean =
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).getBoolean(KEY_INTERCEPT, true)

    /// The end of the pause, kept so that a service the system restarts in
    /// the middle of a pause still ends it on time.
    private fun savePausedUntil(untilMs: Long) {
        pausedUntilMs = untilMs
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putLong(KEY_PAUSED_UNTIL, untilMs)
            .apply()
    }

    /// True while a pause is running. A pause that is over is forgotten here.
    private fun pausedNow(): Boolean {
        val until = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getLong(KEY_PAUSED_UNTIL, 0L)
        if (PauseWindow.isActive(until, System.currentTimeMillis())) {
            pausedUntilMs = until
            return true
        }
        if (until != 0L) savePausedUntil(0L)
        pausedUntilMs = 0L
        return false
    }

    /// Stop filtering until [untilMs] and filter again by itself then, whether
    /// or not the app is still running. The tunnel stays up meanwhile, so the
    /// service keeps its notification and the system keeps it alive.
    private fun pause(untilMs: Long) {
        if (!isRunning) {
            Log.w(TAG, "Ignoring a pause with no tunnel up")
            return
        }
        if (!PauseWindow.isActive(untilMs, System.currentTimeMillis())) {
            Log.w(TAG, "Ignoring a pause that has already ended")
            return
        }
        savePausedUntil(untilMs)
        rebuildTunnel()
    }

    /// Build the running tunnel again for the current pause state.
    private fun rebuildTunnel() {
        if (!isRunning) return
        // Counted queries are written out before the history is reopened.
        flushHistory()
        closeTunnel()
        enterForeground()
        startVpn(loadBypassApps(), loadIntercept())
    }

    /// Ends the pause once its time has passed, looking at the wall clock.
    private fun checkPause() {
        historyHandler.removeCallbacks(pauseChecker)
        if (!isRunning || !builtPaused) return
        if (pausedNow()) {
            historyHandler.postDelayed(
                pauseChecker,
                PauseWindow.nextCheckMs(pausedUntilMs, System.currentTimeMillis()),
            )
            return
        }
        Log.i(TAG, "Pause over; filtering again")
        rebuildTunnel()
    }

    /// Watch the network while the rule can leave one out, so the tunnel
    /// stops or starts filtering when the device moves between networks.
    private fun watchNetwork(force: Boolean = false) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
        val rule = NetworkRule.load(this)
        if (!force && networkCallback != null && rule == watchedRule) return
        unwatchNetwork()
        if (!rule.active) return
        val cm = connectivity ?: return
        // From Android 12 a callback only sees the Wi-Fi name when it asks.
        val callback = if (rule.exceptionsOn && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            NetworkWatcher(ConnectivityManager.NetworkCallback.FLAG_INCLUDE_LOCATION_INFO)
        } else {
            NetworkWatcher()
        }
        try {
            cm.registerDefaultNetworkCallback(callback)
            networkCallback = callback
            watchedRule = rule
        } catch (e: Exception) {
            Log.w(TAG, "Cannot watch the network", e)
        }
    }

    private fun unwatchNetwork() {
        historyHandler.removeCallbacks(networkChecker)
        val callback = networkCallback ?: return
        networkCallback = null
        watchedRule = null
        try {
            connectivity?.unregisterNetworkCallback(callback)
        } catch (e: Exception) {
            Log.w(TAG, "Cannot stop watching the network", e)
        }
    }

    /// This app is kept out of its own tunnel, so its default network is the
    /// real one (Wi-Fi or mobile data), never the tunnel.
    private inner class NetworkWatcher : ConnectivityManager.NetworkCallback {
        constructor() : super()
        constructor(flags: Int) : super(flags)

        override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) {
            val ssid = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                (caps.transportInfo as? WifiInfo)?.let { NetworkRule.normalizeSsid(it.ssid) }
            } else {
                null
            }
            historyHandler.post {
                if (ssid != null) rememberSsid(network, ssid)
                scheduleNetworkCheck()
            }
        }

        override fun onLost(network: Network) {
            historyHandler.post { scheduleNetworkCheck() }
        }
    }

    private fun rememberSsid(network: Network?, ssid: String) {
        namedNetwork = network
        namedSsid = ssid
    }

    private fun scheduleNetworkCheck() {
        historyHandler.removeCallbacks(networkChecker)
        if (isRunning) historyHandler.postDelayed(networkChecker, NETWORK_SETTLE_MS)
    }

    /// Rebuild the tunnel when the network in use now calls for the other
    /// kind. A paused tunnel looks again when the pause ends.
    private fun checkNetwork() {
        if (!isRunning || builtPaused) return
        val wanted = networkAllowsFiltering(builtNetworkFilter)
        if (wanted == builtNetworkFilter) return
        Log.i(TAG, if (wanted) "Filtering on this network" else "Not filtering on this network")
        rebuildTunnel()
    }

    /// Whether the user's network rule lets the tunnel filter on the network
    /// in use now. [current] is what the tunnel does now.
    private fun networkAllowsFiltering(current: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return true
        val rule = NetworkRule.load(this)
        if (!rule.active) return true
        val (transport, network) = currentNetwork()
        val ssid = if (transport == NetworkRule.Transport.WIFI && rule.exceptionsOn) {
            wifiName(network)
        } else {
            null
        }
        return NetworkRule.shouldFilter(rule, transport, ssid, current)
    }

    private fun currentNetwork(): Pair<NetworkRule.Transport, Network?> {
        val cm = connectivity ?: return NetworkRule.Transport.OTHER to null
        return try {
            val network = cm.activeNetwork ?: return NetworkRule.Transport.NONE to null
            val caps = cm.getNetworkCapabilities(network)
                ?: return NetworkRule.Transport.NONE to null
            val transport = when {
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> NetworkRule.Transport.WIFI
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ->
                    NetworkRule.Transport.CELLULAR
                else -> NetworkRule.Transport.OTHER
            }
            transport to network
        } catch (e: Exception) {
            // Filtering is the safe answer to a network that cannot be told.
            NetworkRule.Transport.OTHER to null
        }
    }

    /// The name of the Wi-Fi network in use, or null when Android does not
    /// let this app read it (no location access, or location turned off).
    private fun wifiName(network: Network?): String? {
        val read = try {
            @Suppress("DEPRECATION")
            NetworkRule.normalizeSsid(wifiManager?.connectionInfo?.ssid)
        } catch (e: Exception) {
            null
        }
        if (read != null) {
            rememberSsid(network, read)
            return read
        }
        return if (network != null && network == namedNetwork) namedSsid else null
    }

    /// Private DNS set to a fixed provider ("hostname" mode).
    private fun strictPrivateDns(): Boolean = try {
        Settings.Global.getString(contentResolver, "private_dns_mode") == "hostname"
    } catch (e: Exception) {
        false
    }

    private fun enterForeground() {
        val manager = getSystemService(NotificationManager::class.java)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "AegisNet Shield",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Shows while DNS filtering is active"
                setShowBadge(false)
            }
            manager?.createNotificationChannel(channel)
        }

        // FLAG_IMMUTABLE is mandatory from API 31 (Android 12) — omitting it
        // throws IllegalArgumentException on exactly the devices reported here.
        var pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            pendingFlags = pendingFlags or PendingIntent.FLAG_IMMUTABLE
        }
        val contentIntent = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 0, it, pendingFlags)
        }

        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            // Pre-O there are no channels, so IMPORTANCE_LOW has nothing to
            // apply to and the notification would post at default prominence.
            // PRIORITY_LOW is its equivalent: a quiet, always-present status
            // notification rather than something demanding attention.
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_LOW)
        }

        // Android 12+ defers a foreground-service notification for up to 10s by
        // default. For a VPN the notification IS the confirmation that traffic
        // is being filtered, so it has to appear the moment the tunnel does.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }

        val paused = pausedNow()
        val text = if (paused) {
            val end = java.text.DateFormat.getTimeInstance(java.text.DateFormat.SHORT)
                .format(java.util.Date(pausedUntilMs))
            "Protection paused until $end"
        } else if (networkIdle) {
            "Not filtering on this network"
        } else {
            "DNS filtering is active"
        }
        builder
            .setContentTitle("AegisNet Shield")
            .setContentText(text)
            // Must be a white silhouette with real transparency: Android keeps
            // only the alpha channel and tints it. A colour launcher icon comes
            // out as one solid blob.
            .setSmallIcon(R.drawable.ic_stat_aegis)
            .setOngoing(true)
            .also { b -> contentIntent?.let { b.setContentIntent(it) } }

        if (paused) {
            // The header counts down to the end of the pause by itself, so the
            // time left stays right without posting the notification again.
            builder
                .setWhen(pausedUntilMs)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                .addAction(
                    serviceAction("Resume", serviceIntent(ACTION_RESUME), pendingFlags),
                )
        } else if (!AppLock.isOn(this)) {
            // With the app lock on, a pause needs the PIN, which a
            // notification cannot ask for; the button is left out then.
            builder.addAction(
                serviceAction(
                    "Pause 5 min",
                    serviceIntent(ACTION_PAUSE)
                        .putExtra(EXTRA_PAUSE_FOR_MS, PauseWindow.NOTIFICATION_PAUSE_MS)
                        .putExtra(EXTRA_FROM_SHORTCUT, true),
                    pendingFlags,
                ),
            )
        }
        val notification = builder.build()

        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIFICATION_ID, notification, FGS_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun serviceIntent(action: String): Intent =
        Intent(this, AegisVpnService::class.java).setAction(action)

    /// A notification button that sends [intent] to this service. The service
    /// is in the foreground while the notification shows, so a plain start
    /// reaches it from the background too.
    private fun serviceAction(label: String, intent: Intent, flags: Int): Notification.Action {
        // One request code per action: PendingIntents that differ only in
        // their extras are the same PendingIntent to the system.
        val pending = PendingIntent.getService(this, intent.action.hashCode(), intent, flags)
        return Notification.Action.Builder(
            Icon.createWithResource(this, R.drawable.ic_stat_aegis),
            label,
            pending,
        ).build()
    }

    private fun leaveForeground() {
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            stopForeground(true)
        }
    }

    private fun startVpn(bypassApps: ArrayList<String>, interceptResolvers: Boolean) {
        if (isRunning) {
            publishStartResult(true, null)
            return
        }
        try {
            // DNS-only tunnel: advertise a private DNS server on both families
            // and route ONLY those two addresses into the TUN. Every other
            // packet (including the Rust engine's own upstream DoH lookups for
            // allowed queries) stays on the real network, so nothing loops and
            // non-DNS traffic is untouched. This also removes the need to
            // protect() upstream sockets.
            //
            // With the bypass switch on, public resolver addresses are routed
            // here too (KnownResolvers). A route captures every port, so the
            // engine answers what it cannot filter — TCP with a reset, other
            // UDP with port-unreachable — and apps fall back to the system
            // resolver. This used to swallow the engine's own DoH upstream
            // (https://1.1.1.1/dns-query) and break DNS; since the app excludes
            // itself from the VPN (addDisallowedApplication below), its own
            // sockets never enter the tunnel.
            val builder = Builder()
                .setSession("AegisNet Shield")
                .addAddress("10.0.0.2", 24)
                .addRoute(TUN_DNS_SERVER, 32)
                // The v6 half closes the IPv6 DNS leak that MIUI / Android 14
                // open by handing apps an IPv6 resolver alongside the v4 one.
                .addAddress(TUN_ADDRESS_V6, 128)
                .addRoute(TUN_DNS_SERVER_V6, 128)

            // Strict Private DNS ("hostname" mode) cannot be filtered: Android
            // speaks DoT to its provider for every lookup, on this network
            // too, and a tunnel that forwards nothing cannot carry that. With
            // our DNS server advertised the device was left with no DNS at
            // all. Without one, lookups stay on the real network — unfiltered,
            // which the dashboard warns about. The resolver routes stay out
            // as well: the provider is usually one of those addresses.
            val strictPrivateDns = strictPrivateDns()
            builtForStrictPrivateDns = strictPrivateDns
            // A paused tunnel is built the same way, so DNS goes to the
            // network unfiltered while the tunnel, and with it the service
            // that ends the pause, stays up.
            val paused = pausedNow()
            builtPaused = paused
            // A network the user left out is handled like a pause: the tunnel
            // stays up unfiltered and filters again on a network that is in.
            val wasNetworkIdle = networkIdle
            val networkAllows = networkAllowsFiltering(builtNetworkFilter)
            builtNetworkFilter = networkAllows
            val filtering = !strictPrivateDns && !paused && networkAllows
            if (filtering) {
                builder.addDnsServer(TUN_DNS_SERVER)
                builder.addDnsServer(TUN_DNS_SERVER_V6)
            } else if (paused) {
                Log.i(TAG, "Protection paused; the tunnel will not filter")
            } else if (!networkAllows) {
                Log.i(TAG, "Network left out by the user; the tunnel will not filter")
            } else {
                Log.w(TAG, "Strict Private DNS is on; the tunnel will not filter")
            }
            if (interceptResolvers && filtering) {
                for (address in KnownResolvers.ADDRESSES) {
                    try {
                        builder.addRoute(address, KnownResolvers.prefixLength(address))
                    } catch (e: IllegalArgumentException) {
                        // One bad route must not cost the whole tunnel.
                        Log.w(TAG, "Skipping resolver route $address", e)
                    }
                }
            }

            // Keep this app out of its own tunnel. The engine's upstream socket
            // is not routed in here, but looking up its host name is: inside
            // the VPN this process's resolver is TUN_DNS_SERVER, i.e. the
            // engine itself, which needs that same upstream to answer. With a
            // host-name upstream (https://dns.google/dns-query, tls://dns.google)
            // every lookup waited on itself until it timed out, and DNS went
            // down for the whole device. Excluded, the lookup goes to the
            // network's own resolver; the TUN fd is unaffected.
            builder.addDisallowedApplication(packageName)

            // Add disallowed apps for Split Tunneling
            for (pkg in bypassApps) {
                try {
                    builder.addDisallowedApplication(pkg)
                    Log.i(TAG, "Added bypass application: $pkg")
                } catch (e: Exception) {
                    Log.w(TAG, "Package $pkg not installed on device", e)
                }
            }

            // establish() returns null — it does NOT throw — when the platform
            // refuses the tunnel, which is what MIUI's Security app does when it
            // revokes VPN consent behind the framework's back. The previous code
            // treated that as success and left the UI claiming protection.
            val tun = builder.establish()
            if (tun == null) {
                failStart(ERROR_ESTABLISH_NULL)
                return
            }

            vpnInterface = tun
            isRunning = true
            workers = ThreadPoolExecutor(
                WORKER_THREADS,
                WORKER_THREADS,
                0L,
                TimeUnit.MILLISECONDS,
                ArrayBlockingQueue(WORKER_QUEUE_DEPTH),
            )
            engineGate.tunnelUp()
            // Before the first packet, so its day is counted in local time.
            openHistory()
            vpnThread = Thread(this, "AegisVpnThread").also { it.start() }
            if (paused) checkPause()
            networkIdle = !networkAllows
            watchNetwork()
            publishStartResult(true, null)
            UpdateRestore.remember(this, true)
            // The notification was posted before the tunnel knew the network.
            if (networkIdle || wasNetworkIdle) {
                try {
                    enterForeground()
                } catch (e: Exception) {
                    Log.w(TAG, "Could not update the notification", e)
                }
            }
            publishState(this)
            Log.i(TAG, "Aegis Local VPN Started Successfully with Split Tunneling")
        } catch (e: SecurityException) {
            // Consent was never granted, or another app holds the VPN slot.
            Log.e(TAG, "Denied while establishing the tunnel", e)
            failStart(ERROR_ESTABLISH_DENIED)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start Aegis VPN", e)
            failStart(e.javaClass.simpleName + (e.message?.let { ": $it" } ?: ""))
        }
    }

    /// A tunnel that never came up must not leave a foreground notification
    /// claiming otherwise, and Dart has to hear about it.
    private fun failStart(reason: String) {
        isRunning = false
        UpdateRestore.remember(this, false)
        publishStartResult(false, reason)
        publishState(this)
        leaveForeground()
        stopSelf()
    }

    /// Takes the tunnel down and leaves the service itself running.
    private fun closeTunnel() {
        isRunning = false
        // Drop in-flight work before the fd goes away, so workers are not
        // left writing to a closed descriptor.
        workers?.shutdownNow()
        workers = null
        vpnInterface?.close()
        vpnInterface = null
        vpnThread?.interrupt()
        vpnThread = null
    }

    private fun stopVpn() {
        isRunning = false
        historyHandler.removeCallbacks(historyFlusher)
        historyHandler.removeCallbacks(pauseChecker)
        unwatchNetwork()
        builtNetworkFilter = true
        // Turning protection off ends a pause; the next start filters.
        savePausedUntil(0L)
        flushHistory()
        markTunnelDown()
        publishState(this)
        try {
            closeTunnel()
            leaveForeground()
            stopSelf()
            Log.i(TAG, "Aegis Local VPN Stopped")
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping VPN", e)
        }
    }

    /// Reads the TUN and hands each packet to the worker pool.
    ///
    /// The read stays on this one thread — a single fd wants a single reader —
    /// but filtering does not. `nativeProcessPacket` blocks for the whole
    /// upstream DoH round trip on a cache miss, so doing it here made every
    /// other DNS query on the device queue behind that one lookup.
    override fun run() {
        val pfd = vpnInterface ?: return
        val inputStream = FileInputStream(pfd.fileDescriptor)
        val outputStream = FileOutputStream(pfd.fileDescriptor)
        val buffer = ByteArray(32767)
        val waitFor = arrayOf(
            StructPollfd().apply {
                fd = pfd.fileDescriptor
                events = OsConstants.POLLIN.toShort()
            },
        )

        // Tied to its own descriptor: after a rebuild isRunning is true again,
        // and this thread must not go on reading a tunnel that is gone.
        while (isRunning && vpnInterface === pfd) {
            try {
                // The tunnel's descriptor does not block: read() answers 0 at
                // once when no packet waits, and reading in a loop kept a whole
                // core busy for as long as protection was on.
                waitFor[0].revents = 0
                if (Os.poll(waitFor, READ_WAIT_MS) == 0) continue
                if (!isRunning || vpnInterface !== pfd) break
                val length = inputStream.read(buffer)
                if (length <= 0) continue
                if (!nativeAvailable) continue

                // buffer is reused by the next read, so the worker gets a copy.
                val packet = buffer.copyOf(length)
                try {
                    workers?.execute { filterAndReply(packet, outputStream) }
                } catch (e: RejectedExecutionException) {
                    // Every worker is busy and the queue is full: the upstream
                    // is struggling. Dropping is what a resolver under load does
                    // anyway, and the client will retry — but count it, because
                    // it is invisible otherwise.
                    droppedUnderLoad.incrementAndGet()
                }
            } catch (e: Exception) {
                if (!isRunning || vpnInterface !== pfd) break
                Log.e(TAG, "Error reading from the TUN interface", e)
            }
        }
    }

    /// The app whose DNS query this is, for the per-app statistics. Android
    /// 10+ lets the active VPN ask who owns a connection; the system resolver
    /// tags its query sockets with the requesting app, so this names the app,
    /// not the resolver. Anything that goes wrong only costs the attribution.
    private fun ownerUid(packet: ByteArray): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return UNKNOWN_UID
        val endpoints = PacketEndpoints.parse(packet) ?: return UNKNOWN_UID
        return try {
            val uid = connectivity?.getConnectionOwnerUid(
                OsConstants.IPPROTO_UDP,
                InetSocketAddress(endpoints.source, endpoints.sourcePort),
                InetSocketAddress(endpoints.destination, endpoints.destinationPort),
            ) ?: Process.INVALID_UID
            if (uid == Process.INVALID_UID) UNKNOWN_UID else uid
        } catch (e: Exception) {
            UNKNOWN_UID
        }
    }

    private fun filterAndReply(packet: ByteArray, outputStream: FileOutputStream) {
        try {
            // Asked first: the port may belong to another app after the wait.
            val uid = ownerUid(packet)
            engineGate.await()
            val reply = nativeProcessPacket(packet, uid)

            // An empty reply means the packet was not a parseable IPv4/IPv6 UDP
            // DNS query. Only TUN_DNS_SERVER and TUN_DNS_SERVER_V6 are routed
            // into this interface, so that is a malformed datagram aimed at our
            // virtual resolver, and dropping it is correct.
            if (reply.isEmpty()) return

            // Every DNS query gets an answer here: blocked (NXDOMAIN),
            // SafeSearch-rewritten, cached, resolved upstream by the engine's
            // own DoH client, or SERVFAIL when that upstream is unreachable. No
            // VpnService.protect() is needed — the DoH socket is not routed into
            // the TUN, only TUN_DNS_SERVER is.
            //
            // Workers finish out of order, so writes are serialised: two threads
            // writing the same stream can interleave into a torn packet.
            synchronized(tunWriteLock) {
                outputStream.write(reply)
            }
        } catch (e: InterruptedException) {
            // The tunnel this lookup came from is gone.
        } catch (e: Exception) {
            if (isRunning) Log.e(TAG, "Error handling TUN packet", e)
        }
    }

    /// The system tears the tunnel down without going through stopVpn() when
    /// the user revokes consent from Settings — MIUI does this routinely. Dart
    /// must not keep showing "protected" afterwards.
    override fun onRevoke() {
        Log.w(TAG, "VPN consent revoked by the system")
        markTunnelDown(ERROR_ESTABLISH_DENIED)
        UpdateRestore.remember(this, false)
        stopVpn()
        super.onRevoke()
    }

    override fun onDestroy() {
        contentResolver.unregisterContentObserver(privateDnsObserver)
        if (packageReceiverOn) {
            packageReceiverOn = false
            try {
                unregisterReceiver(packageReceiver)
            } catch (e: Exception) {
                Log.w(TAG, "Cannot stop watching for new apps", e)
            }
        }
        stopVpn()
        super.onDestroy()
    }
}
