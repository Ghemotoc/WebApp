/*
 * Tests the phone's time zone and the emails about messages (S1-E16-37; stories S1-E7-04 and IDEAS-2).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer

/** The switches table with one switch. */
private class Switches(private val isOn: Boolean) : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(
            DataJson.decodeFromString(ListSerializer(row), """[{"key":"member_time_zone","is_enabled":$isOn}]"""),
        )

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)
}

@OptIn(ExperimentalCoroutinesApi::class)
class TimeZoneKeeperTest {
    private val signIn = MutableStateFlow(SignInState.SignedOut)
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = signIn
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }
    private val calls = DatabaseByName(mapOf("save_my_time_zone" to "true", "set_message_emails" to "{}"))

    private fun TestScope.keeper(isOn: Boolean) =
        TimeZoneKeeper(calls, Switches(isOn), session, { "Europe/Stockholm" }, backgroundScope)

    @Test
    fun theZoneGoesOnceForEachVisitOfAMember() = runTest {
        val keeper = keeper(isOn = true)
        keeper.start()
        keeper.start()
        runCurrent()
        assertTrue(calls.names.isEmpty(), "nobody is signed in")
        signIn.value = SignInState.SignedIn
        runCurrent()
        assertEquals(listOf("save_my_time_zone"), calls.names)
        assertEquals("""{"device_time_zone":"Europe/Stockholm"}""", calls.sentArgs["save_my_time_zone"].toString())
    }

    @Test
    fun nothingGoesWhileTheSwitchIsOff() = runTest {
        signIn.value = SignInState.SignedIn
        val keeper = keeper(isOn = false)
        keeper.start()
        runCurrent()
        assertTrue(calls.names.isEmpty())
        assertEquals(DataResult.Success(false), keeper.followsOwnClock())
    }

    @Test
    fun under18OnlyQuietHoursThatCoverTheNightCanBePicked() {
        val emails = MessageEmails(hasQuietHours = false)
        assertTrue(emails.showsHours)
        assertEquals("12:00" to "22:00", emails.startTimes().let { it.first() to it.last() })
        assertEquals("07:00" to "12:00", emails.endTimes().let { it.first() to it.last() })
    }

    @Test
    fun anAdultPicksAnyHalfHourButNotTheSameOneTwice() {
        val emails = MessageEmails(quietFrom = "22:10", quietUntil = "06:30", mustKeepQuietHours = false)
        assertEquals("22:10", emails.startTimes().single { it.endsWith("10") })
        assertFalse("06:30" in emails.startTimes())
        assertEquals(48, emails.endTimes().size)
    }

    @Test
    fun theChoicesAreReadAndSavedInOnePiece() = runTest {
        val answer = """{"audience":"nobody","age_group":"adult","adults_may_message":false,
            "email":{"emails_on":false,"quiet_hours_on":false,"quiet_from":"23:00","quiet_until":"08:00","must_keep_quiet_hours":false}}"""
        val read = MemberSettingsRepository(DatabaseByName(mapOf("my_message_settings" to answer)), UnavailableTableReads).messages()
        val emails = assertIs<DataResult.Success<MessageSettings>>(read).value.emails
        assertFalse(emails.areOn || emails.showsHours)
        assertEquals(DataResult.Success(Unit), MemberSettingsRepository(calls, UnavailableTableReads).setMessageEmails(emails.copy(areOn = true)))
        assertEquals(
            """{"wanted_emails_on":true,"wanted_from":"23:00","wanted_quiet_hours_on":false,"wanted_until":"08:00"}""",
            calls.sentArgs["set_message_emails"].toString(),
        )
    }
}
