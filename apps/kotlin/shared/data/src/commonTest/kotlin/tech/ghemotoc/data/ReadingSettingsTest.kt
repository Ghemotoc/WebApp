/*
 * Tests the reading settings: what is read, what is sent, and when (APPS-RS-1).
 * Who calls it: the shared data tests on every platform. The rules themselves (night hours, text
 * sizes) are tested with the website's cases in :shared:core.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.database.ReadingPaper
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

private const val SAVED_ROW = """[{"font":"dyslexia_friendly","text_size":22,"line_spacing":"wide",
    "line_width":"narrow","paper":"sepia","night_by_clock":true,"night_from":"22:30:00",
    "night_until":"06:00:00","reading_ruler":true,"time_left":"page","side_panel":false}]"""

/** Longer than the pause the keeper waits for. */
private const val AFTER_THE_PAUSE = 700L

@OptIn(ExperimentalCoroutinesApi::class)
class ReadingSettingsTest {
    private val signIn = MutableStateFlow(SignInState.Checking)
    private val session = object : SessionRepository {
        override val signInState: Flow<SignInState> = signIn
        override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
    }

    /** The account: a row that can be read or not, and every save asked for. */
    private class Account(var rows: String = "[]") : TableReads, DatabaseCalls {
        var problem: DataProblem? = null
        val saves = mutableListOf<JsonObject>()

        override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
            problem?.let { DataResult.Failure(it) }
                ?: DataResult.Success(DataJson.decodeFromString(ListSerializer(row), rows))

        override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
            problem?.let { return DataResult.Failure(it) }
            assertEquals("save_reading_settings", name)
            saves.add(requireNotNull(args))
            return DataResult.Success(DataJson.decodeFromString(result, "{}"))
        }
    }

    private fun TestScope.keeper(account: Account, device: DeviceStore = MemoryDeviceStore()) =
        ReadingSettingsKeeper(ReadingSettingsRepository(account, account), device, session, backgroundScope)

    private fun TestScope.pause() {
        advanceTimeBy(AFTER_THE_PAUSE)
        runCurrent()
    }

    @Test
    fun aMemberSeesTheSettingsOfTheAccount() = runTest {
        val keeper = keeper(Account(SAVED_ROW))
        signIn.value = SignInState.SignedIn
        runCurrent()

        val settings = keeper.state.value.settings
        assertEquals(ReadingFont.DYSLEXIA_FRIENDLY, settings.font)
        assertEquals(22, settings.textSize)
        assertEquals("22:30", settings.nightFrom)
        assertEquals(TimeLeftPlace.Page, settings.timeLeft)
        assertFalse(settings.sidePanel)
    }

    @Test
    fun aChoiceThisAppDoesNotKnowReadsAsTheDefault() = runTest {
        val keeper = keeper(Account("""[{"font":"a_new_font","text_size":99,"paper":"grey"}]"""))
        signIn.value = SignInState.SignedIn
        runCurrent()

        assertEquals(ReadingSettings(paper = ReadingPaper.GREY), keeper.state.value.settings)
    }

    @Test
    fun aChangeShowsAtOnceAndIsSavedOnceAfterAPause() = runTest {
        val account = Account(SAVED_ROW)
        val keeper = keeper(account)
        signIn.value = SignInState.SignedIn
        runCurrent()

        for (size in 23..26) keeper.change { it.copy(textSize = size) }
        assertEquals(26, keeper.state.value.settings.textSize)
        assertEquals(0, account.saves.size)
        pause()

        // The whole set goes, with the member's other choices as they were.
        val sent = account.saves.single()
        assertEquals(JsonPrimitive(26), sent["wanted_text_size"])
        assertEquals(JsonPrimitive("dyslexia_friendly"), sent["wanted_font"])
        assertEquals(JsonPrimitive("page"), sent["wanted_time_left"])
    }

    @Test
    fun followTheDeviceIsSentAsNull() = runTest {
        val account = Account(SAVED_ROW)
        val keeper = keeper(account)
        signIn.value = SignInState.SignedIn
        runCurrent()
        keeper.change { it.copy(textSize = null, nightFrom = null) }
        pause()

        assertEquals<Any?>(JsonNull, account.saves.single()["wanted_text_size"])
        assertEquals<Any?>(JsonNull, account.saves.single()["wanted_night_from"])
    }

    @Test
    fun nothingIsSavedOverAnAccountThatCouldNotBeRead() = runTest {
        val account = Account(SAVED_ROW).apply { problem = DataProblem.Offline }
        val keeper = keeper(account)
        signIn.value = SignInState.SignedIn
        runCurrent()
        assertTrue(keeper.state.value.couldNotLoad)

        keeper.change { it.copy(paper = ReadingPaper.BLACK) }
        pause()
        assertEquals(0, account.saves.size)
        assertTrue(keeper.state.value.couldNotSave)
        assertEquals(ReadingPaper.BLACK, keeper.state.value.settings.paper)

        // Back online: the account is read first, and only the reader's change goes on top.
        account.problem = null
        keeper.tryAgain()
        pause()
        assertEquals(JsonPrimitive("black"), account.saves.single()["wanted_paper"])
        assertEquals(JsonPrimitive(22), account.saves.single()["wanted_text_size"])
        assertFalse(keeper.state.value.couldNotSave)
        assertFalse(keeper.state.value.couldNotLoad)
    }

    @Test
    fun aFailedSaveKeepsTheChangeForTheNextOne() = runTest {
        val account = Account(SAVED_ROW)
        val keeper = keeper(account)
        signIn.value = SignInState.SignedIn
        runCurrent()
        account.problem = DataProblem.ServerError
        keeper.change { it.copy(paper = ReadingPaper.GREY) }
        pause()
        assertTrue(keeper.state.value.couldNotSave)

        account.problem = null
        keeper.change { it.copy(textSize = 18) }
        pause()
        assertEquals(JsonPrimitive("grey"), account.saves.single()["wanted_paper"])
        assertEquals(JsonPrimitive(18), account.saves.single()["wanted_text_size"])
    }

    @Test
    fun aVisitorsSettingsStayOnTheDevice() = runTest {
        val account = Account()
        val device = MemoryDeviceStore()
        val keeper = keeper(account, device)
        signIn.value = SignInState.SignedOut
        runCurrent()
        keeper.change { it.copy(font = ReadingFont.SANS, nightFrom = "21:00") }
        pause()
        assertEquals(0, account.saves.size)

        // The next start reads the same copy.
        val next = keeper(account, device)
        runCurrent()
        assertEquals(ReadingSettings(font = ReadingFont.SANS, nightFrom = "21:00"), next.state.value.settings)
    }

    @Test
    fun signingOutForgetsTheMembersSettings() = runTest {
        val account = Account(SAVED_ROW)
        val keeper = keeper(account)
        signIn.value = SignInState.SignedIn
        runCurrent()
        keeper.change { it.copy(textSize = 28) }
        signIn.value = SignInState.SignedOut
        pause()

        assertEquals(ReadingSettings(), keeper.state.value.settings)
        assertEquals(0, account.saves.size)
    }

    @Test
    fun aBrokenCopyOnTheDeviceReadsAsTheDefaults() = runTest {
        val device = object : DeviceStore {
            override fun read(key: String) = "not json"
            override fun write(key: String, text: String) = Unit
            override fun remove(key: String) = Unit
        }
        val keeper = keeper(Account(), device)
        signIn.value = SignInState.SignedOut
        runCurrent()

        assertEquals(ReadingSettings(), keeper.state.value.settings)
        assertTrue(keeper.state.value.isLoaded)
    }

    @Test
    fun aPaperPickedByHandWinsOverTheNightHours() {
        val settings = ReadingSettings(nightByClock = true, nightFrom = "22:00", nightUntil = "06:00")
        val elevenAtNight = 23 * 60
        assertEquals(ReadingPaper.BLACK, chapterPaper(settings, elevenAtNight, null))
        assertEquals(ReadingPaper.SEPIA, chapterPaper(settings, elevenAtNight, ReadingPaper.SEPIA))
        assertEquals(ReadingPaper.WHITE, chapterPaper(settings, 12 * 60, null))
        assertEquals(ReadingPaper.WHITE, chapterPaper(settings.copy(nightByClock = false), elevenAtNight, null))
    }

    @Test
    fun theDeviceClockGivesAMinuteOfTheDay() {
        assertTrue(minutesIntoTheDay() in 0 until 24 * 60)
    }
}
