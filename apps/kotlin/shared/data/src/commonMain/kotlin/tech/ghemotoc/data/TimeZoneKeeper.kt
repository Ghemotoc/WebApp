/*
 * Tells the member's account which clock their phone follows, so quiet hours and reminders come at
 * the right hour (S1-E16-37; the website's useSaveTimeZone, story S1-E7-04).
 * Who calls it: AccountClosingGate, which stands around every screen, and Settings › Messages, both
 * through GhemotocBackend.timeZone.
 * What it calls next: the member_time_zone switch, then the database function save_my_time_zone().
 *
 * Only the zone's name goes, such as "Europe/Stockholm", never a place on a map. Nothing goes while
 * the switch is off, because the Privacy notice has to name the time zone first (S1-E7-04).
 */
package tech.ghemotoc.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import kotlinx.datetime.TimeZone
import tech.ghemotoc.core.database.SaveMyTimeZoneRpc

/** The switch that lets the phone's time zone be used. */
private const val TIME_ZONE_SWITCH = "member_time_zone"

/** Sends the zone once each time a member opens the app or signs in. */
class TimeZoneKeeper internal constructor(
    private val calls: DatabaseCalls,
    private val tables: TableReads,
    private val session: SessionRepository,
    private val deviceZone: () -> String = { TimeZone.currentSystemDefault().id },
    // One scope for the app's life: it must not depend on which screen is open.
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private var isFollowing = false

    /** Starts following the sign-in state; a second call changes nothing. */
    fun start() {
        if (isFollowing) return
        isFollowing = true
        scope.launch {
            session.signInState.distinctUntilChanged().collectLatest { if (it == SignInState.SignedIn) sendZone() }
        }
    }

    /** True when times follow the member's own clock; until then they are Romanian time. */
    suspend fun followsOwnClock(): DataResult<Boolean> =
        tables.rows("feature_flags", "key,is_enabled", FlagRow.serializer()).map { flags ->
            flags.isOn(TIME_ZONE_SWITCH, otherwise = false)
        }

    /** Sends the zone. A failure waits for the next visit: quiet hours work without it. */
    private suspend fun sendZone() {
        if (followsOwnClock() != DataResult.Success(true)) return
        calls.call(
            SaveMyTimeZoneRpc.NAME,
            SaveMyTimeZoneRpc.Args(deviceZone()),
            SaveMyTimeZoneRpc.Args.serializer(),
            SaveMyTimeZoneRpc.result,
        )
    }
}
