package com.aegisnet.app

import android.content.Context

/**
 * What happens to an app installed while protection is on.
 *
 * The user picks a default in Settings: filter it like every other app (the
 * default, and what always happened before), leave it out of the VPN, or
 * block its lookups the way "Block an app" does. Leaving out and blocking
 * always come with a notification whose buttons change the choice; filtering
 * does only when the user asked to hear about every new app.
 *
 * Dart owns the lists of left-out and blocked apps. A choice made here waits
 * in [NewAppStore] until Dart takes it into those lists, and meanwhile the
 * tunnel's own exclusions already follow it. This object uses no Android
 * types so it can be tested on its own.
 */
object NewAppPolicy {
    const val FILTER = "filter"
    const val EXCLUDE = "exclude"
    const val BLOCK = "block"

    /// Settings the Dart side keeps in "FlutterSharedPreferences".
    const val PREF_POLICY = "flutter.new_app_policy"
    const val PREF_NOTIFY = "flutter.new_app_notify"

    /// The packages that already have a choice, as Dart last saved them:
    /// "package=exclude,package=block".
    const val PREF_CHOICES = "flutter.app_choices"

    /// The notification's text in the app's language, one key each.
    const val PREF_TEXT_PREFIX = "flutter.new_app_text_"

    private val CHOICES = listOf(FILTER, EXCLUDE, BLOCK)

    /// Used for any text Dart has not saved yet.
    val ENGLISH = mapOf(
        "title" to "New app: %s",
        "filter" to "Its lookups go through the filter.",
        "exclude" to "Left out of the VPN, so it is not filtered.",
        "block" to "Its lookups are blocked.",
        "action_filter" to "Filter",
        "action_exclude" to "Leave out",
        "action_block" to "Block",
        "channel" to "New apps",
    )

    /// The saved default, or [FILTER] for a value this version does not know.
    /// Blocking needs Android 10, which names the app behind a lookup.
    fun parse(stored: String?, perAppSupported: Boolean): String = when (stored) {
        EXCLUDE -> EXCLUDE
        BLOCK -> if (perAppSupported) BLOCK else FILTER
        else -> FILTER
    }

    private fun strength(choice: String): Int = when (choice) {
        BLOCK -> 2
        FILTER -> 1
        else -> 0
    }

    /// True when going [from] one choice [to] another weakens protection.
    fun loosens(from: String, to: String): Boolean = strength(to) < strength(from)

    /// What to do about a new install: [record] the choice for Dart, and
    /// [notify] the user.
    data class Plan(val choice: String, val record: Boolean, val notify: Boolean)

    /// The plan for [pkg], or null to leave it alone: an update, this app
    /// itself, an app that already has a choice ([existing], such as a blocked
    /// app installed again), or the default with notifications off.
    fun planFor(
        pkg: String,
        ownPackage: String,
        replacing: Boolean,
        existing: String?,
        policy: String,
        notify: Boolean,
    ): Plan? {
        if (replacing || pkg == ownPackage || existing != null) return null
        if (policy == FILTER && !notify) return null
        return Plan(policy, record = policy != FILTER, notify = true)
    }

    /// The choice to apply again when [pkg] is installed while it already has
    /// one ([existing]), such as a blocked app removed and installed again;
    /// null when there is nothing to do. A new install runs under a new UID,
    /// and both blocking and the VPN's exclusions go by UID, so the choice
    /// would otherwise keep pointing at the old one. An update keeps its UID.
    fun reapplyFor(pkg: String, ownPackage: String, replacing: Boolean, existing: String?): String? {
        if (replacing || pkg == ownPackage) return null
        return existing?.takeIf { it == BLOCK || it == EXCLUDE }
    }

    /// The buttons for an app whose choice is [current]: the other choices,
    /// and with the app lock on only those that do not weaken protection,
    /// since a notification cannot ask for the PIN.
    fun actionsFor(current: String, appLockOn: Boolean, perAppSupported: Boolean): List<String> =
        CHOICES.filter { accepts(current, it, appLockOn, perAppSupported) }

    /// Whether a button may change [current] to [requested].
    fun accepts(
        current: String,
        requested: String,
        appLockOn: Boolean,
        perAppSupported: Boolean,
    ): Boolean {
        if (requested !in CHOICES || requested == current) return false
        if (requested == BLOCK && !perAppSupported) return false
        return !(appLockOn && loosens(current, requested))
    }

    /// Dart's saved choices; anything malformed is skipped.
    fun parseChoices(saved: String?): Map<String, String> {
        val choices = LinkedHashMap<String, String>()
        for (part in saved.orEmpty().split(',')) {
            val at = part.indexOf('=')
            if (at <= 0) continue
            val choice = part.substring(at + 1)
            if (choice == EXCLUDE || choice == BLOCK) choices[part.substring(0, at)] = choice
        }
        return choices
    }

    /// The choice [pkg] has now, or null for none (it is filtered): one still
    /// waiting for Dart first, then Dart's, then the tunnel's own exclusions.
    fun choiceOf(
        pkg: String,
        saved: Map<String, String>,
        tunnelBypass: Set<String>,
        waiting: Map<String, String>,
    ): String? = waiting[pkg] ?: saved[pkg] ?: if (pkg in tunnelBypass) EXCLUDE else null

    /// The tunnel's exclusions once the [waiting] choices are applied: a
    /// left-out app is added, a filtered or blocked one taken out (a blocked
    /// app has to stay in the tunnel for its lookups to be refused).
    fun withChoices(bypass: Collection<String>, waiting: Map<String, String>): ArrayList<String> {
        val next = LinkedHashSet(bypass)
        for ((pkg, choice) in waiting) {
            if (choice == EXCLUDE) next.add(pkg) else next.remove(pkg)
        }
        return ArrayList(next)
    }

    class Texts(private val lookup: (String) -> String?) {
        private fun get(key: String): String = lookup(key) ?: ENGLISH.getValue(key)
        fun title(label: String): String = get("title").replace("%s", label)
        fun state(choice: String): String = get(choice)
        fun action(choice: String): String = get("action_$choice")
        val channel: String get() = get("channel")
    }

    /// The notification's text: what Dart saved, else English.
    fun texts(lookup: (String) -> String?): Texts =
        Texts { key -> lookup(key)?.takeIf { it.isNotBlank() } }
}

/**
 * Choices made on this side and not yet taken by Dart: package to choice.
 * One per package; a later choice replaces the earlier one.
 */
object NewAppStore {
    private const val PREFS = "aegis_new_apps"

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun put(context: Context, pkg: String, choice: String) {
        prefs(context).edit().putString(pkg, choice).commit()
    }

    fun waiting(context: Context): Map<String, String> =
        prefs(context).all.mapNotNull { (k, v) -> (v as? String)?.let { k to it } }.toMap()

    /// Hand the waiting choices over and forget them.
    fun take(context: Context): Map<String, String> {
        val taken = waiting(context)
        if (taken.isNotEmpty()) prefs(context).edit().clear().commit()
        return taken
    }
}
