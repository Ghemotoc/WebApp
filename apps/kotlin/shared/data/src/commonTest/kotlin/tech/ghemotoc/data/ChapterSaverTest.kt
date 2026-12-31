/*
 * Tests how a chapter saves itself while it is written (S1-E16-13): the pause, one save at a time,
 * no connection, another device, and the texts this phone keeps.
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Longer than the pause before a save, and than the pause before a new try, in milliseconds. */
private const val AFTER_THE_PAUSE = 600L
private const val AFTER_THE_RETRY = 10_100L
private const val A_MINUTE = 61_000L

@OptIn(ExperimentalCoroutinesApi::class)
class ChapterSaverTest {
    private val account = FakeWritingAccount()
    private val device = MemoryDeviceStore()
    private val kept = KeptDrafts(device)
    private val session = FakeWriterSession()

    private fun TestScope.desk() =
        WritingDesk(
            WritingRepository(account, account),
            kept,
            session,
            PublishingRepository(account, account),
            ChapterHistoryRepository(account, account),
            account,
            backgroundScope,
        )

    private fun TestScope.openChapter(): ChapterSaver = desk().open("ch4").also { runCurrent() }

    private fun TestScope.wait(millis: Long) {
        advanceTimeBy(millis)
        runCurrent()
    }

    private fun ChapterSaver.write(body: String) = type { it.copy(body = body) }

    private val ChapterSaver.page get() = assertIs<ChapterSheet.Open>(sheet.value)

    @Test
    fun aChapterOpensWithItsTextAndSavesNothingByItself() = runTest {
        val saver = openChapter()
        wait(A_MINUTE)
        assertEquals("It rained.", saver.page.words.body)
        assertEquals("Under the Lift", saver.page.place.storyTitle)
        assertEquals(SaveState.Idle, saver.page.save)
        assertTrue(account.sent.isEmpty())
    }

    @Test
    fun theTextSavesByItselfHalfASecondAfterTheTypingStops() = runTest {
        val saver = openChapter()
        saver.write("It rained a")
        wait(300)
        saver.write("It rained all night.")
        wait(300)
        assertEquals(SaveState.Unsaved, saver.page.save)
        wait(AFTER_THE_PAUSE)
        assertEquals(listOf("It rained all night."), account.sent)
        assertEquals(4, account.version)
        assertEquals(SaveState.Saved, saver.page.save)
        assertNull(kept.read("lia", "ch4"))
    }

    @Test
    fun whatIsTypedDuringASaveGoesWithTheNextOne() = runTest {
        val saver = openChapter()
        account.delayInMillis = 2_000
        saver.write("One")
        wait(AFTER_THE_PAUSE)
        assertEquals(SaveState.Saving, saver.page.save)
        saver.write("One two")
        wait(5_000)
        assertEquals(listOf("One", "One two"), account.sent)
        assertEquals("One two", account.body)
        assertEquals(5, account.version)
        assertEquals(SaveState.Saved, saver.page.save)
    }

    @Test
    fun withoutAConnectionTheTextStaysOnThePhoneAndGoesLater() = runTest {
        val saver = openChapter()
        account.problem = DataProblem.Offline
        saver.write("Written in the lift.")
        wait(AFTER_THE_PAUSE)
        assertEquals(SaveState.OnDevice, saver.page.save)
        assertEquals("Written in the lift.", kept.read("lia", "ch4")?.words?.body)

        account.problem = null
        wait(AFTER_THE_RETRY)
        assertEquals("Written in the lift.", account.body)
        assertEquals(SaveState.Saved, saver.page.save)
        assertTrue(kept.of("lia").isEmpty())
    }

    @Test
    fun aNewerTextFromAnotherDeviceIsNeverOverwritten() = runTest {
        val saver = openChapter()
        account.body = "Typed on the laptop."
        account.version = 7
        saver.write("Typed on the phone.")
        wait(A_MINUTE)

        val conflict = assertIs<SaveState.Conflict>(saver.page.save)
        assertEquals("Typed on the laptop.", conflict.other?.words?.body)
        assertEquals("Typed on the phone.", saver.page.words.body)
        assertEquals("Typed on the laptop.", account.body)
        assertEquals("Typed on the phone.", kept.read("lia", "ch4")?.words?.body)
    }

    @Test
    fun theWriterCanKeepThePhonesText() = runTest {
        val saver = openChapter()
        account.version = 7
        account.body = "Typed on the laptop."
        saver.write("Typed on the phone.")
        wait(AFTER_THE_PAUSE)
        saver.keepThisText()
        wait(AFTER_THE_PAUSE)
        assertEquals("Typed on the phone.", account.body)
        assertEquals(8, account.version)
        assertEquals(SaveState.Saved, saver.page.save)
        assertEquals(listOf("Typed on the laptop."), account.history)
    }

    @Test
    fun theWriterCanKeepTheOtherText() = runTest {
        val saver = openChapter()
        account.version = 7
        account.body = "Typed on the laptop."
        saver.write("Typed on the phone.")
        wait(AFTER_THE_PAUSE)
        val before = saver.page.edition
        saver.keepOtherText()
        wait(A_MINUTE)
        assertEquals("Typed on the laptop.", saver.page.words.body)
        assertEquals(before + 1, saver.page.edition)
        assertEquals(7, account.version)
        assertTrue(kept.of("lia").isEmpty())
        assertEquals(listOf("Typed on the phone."), account.history)
    }

    @Test
    fun bothTextsStayWhenHistoryCannotTakeTheOtherOne() = runTest {
        val saver = openChapter()
        account.version = 7
        account.body = "Typed on the laptop."
        saver.write("Typed on the phone.")
        wait(AFTER_THE_PAUSE)
        // No connection, then an answer that isn't one of the safe ones; for each of the two picks.
        listOf(saver::keepThisText, saver::keepOtherText).forEach { pick ->
            account.problem = DataProblem.Offline
            pick()
            wait(AFTER_THE_PAUSE)
            assertEquals(VersionChoice.Failed, assertIs<SaveState.Conflict>(saver.page.save).choice)
            account.problem = null
            account.historyStatus = "not_active"
            pick()
            wait(AFTER_THE_PAUSE)
            assertEquals(VersionChoice.Failed, assertIs<SaveState.Conflict>(saver.page.save).choice)
        }
        assertEquals("Typed on the phone.", saver.page.words.body)
        assertEquals("Typed on the laptop.", account.body)
        assertEquals("Typed on the phone.", kept.read("lia", "ch4")?.words?.body)
        // Once History works again, the same pick goes through.
        account.historyStatus = "already_kept"
        saver.keepOtherText()
        wait(AFTER_THE_PAUSE)
        assertEquals("Typed on the laptop.", saver.page.words.body)
    }

    @Test
    fun nothingChangesOnScreenBeforeTheOtherTextIsSafe() = runTest {
        val saver = openChapter()
        account.version = 7
        account.body = "Typed on the laptop."
        saver.write("Typed on the phone.")
        wait(AFTER_THE_PAUSE)
        account.delayInMillis = 2_000
        saver.keepOtherText()
        wait(AFTER_THE_PAUSE)
        assertEquals(VersionChoice.Keeping, assertIs<SaveState.Conflict>(saver.page.save).choice)
        assertEquals("Typed on the phone.", saver.page.words.body)
        wait(2_000)
        assertEquals("Typed on the laptop.", saver.page.words.body)
    }

    @Test
    fun aSaveWhoseAnswerWasLostIsNotTakenForAnotherDevice() = runTest {
        val saver = openChapter()
        account.losesTheNextAnswer = true
        saver.write("Saved, but nobody said so.")
        wait(AFTER_THE_PAUSE)
        assertEquals(SaveState.OnDevice, saver.page.save)
        wait(AFTER_THE_RETRY)
        assertEquals(SaveState.Saved, saver.page.save)
        assertEquals(4, account.version)

        saver.write("And it goes on.")
        wait(AFTER_THE_PAUSE)
        assertEquals("And it goes on.", account.body)
    }

    @Test
    fun closingTheEditorAtOnceStillSaves() = runTest {
        val desk = desk()
        val saver = desk.open("ch4").also { runCurrent() }
        saver.write("The last word")
        desk.leave(saver)
        runCurrent()
        assertEquals("The last word", account.body)
        assertTrue(desk.open("ch4") !== saver)
    }

    @Test
    fun theListsHearAboutAClosedChapterOnlyAfterItsLastSave() = runTest {
        account.delayInMillis = 300
        val desk = desk()
        val saver = desk.open("ch4").also { runCurrent() }
        saver.write("It rained twice.")
        desk.leave(saver)
        wait(200)
        assertEquals(0, desk.closedChapters.value)
        wait(200)
        assertEquals(1, desk.closedChapters.value)
        assertEquals("It rained twice.", account.body)
    }

    @Test
    fun aTextKeptOnThePhoneOpensWithoutAConnection() = runTest {
        account.problem = DataProblem.Offline
        kept.keep(KeptDraft("lia", ChapterPlace("ch4", "under-the-lift", "Under the Lift", 4), ChapterWords("T", "Kept"), 3))
        val saver = openChapter()
        assertEquals("Kept", saver.page.words.body)
        assertEquals(SaveState.OnDevice, saver.page.save)

        account.problem = null
        wait(AFTER_THE_RETRY)
        assertEquals("Kept", account.body)
    }

    @Test
    fun aKeptTextWrittenOnAnOlderVersionAsksTheWriter() = runTest {
        kept.keep(KeptDraft("lia", ChapterPlace("ch4", "under-the-lift", "Under the Lift", 4), ChapterWords("T", "Kept"), 2))
        val saver = openChapter()
        assertIs<SaveState.Conflict>(saver.page.save)
        assertTrue(account.sent.isEmpty())
    }

    @Test
    fun aChapterThatCannotBeReadSaysWhyAndCanBeTriedAgain() = runTest {
        account.problem = DataProblem.Offline
        val saver = openChapter()
        assertEquals(ChapterSheet.Problem(DataProblem.Offline), saver.sheet.value)
        account.problem = null
        saver.tryAgain()
        runCurrent()
        assertEquals("It rained.", saver.page.words.body)
    }

    @Test
    fun aTextThatIsTooLongIsKeptAndNotSent() = runTest {
        val saver = openChapter()
        saver.type { it.copy(title = "a".repeat(LONGEST_CHAPTER_TITLE + 1)) }
        wait(A_MINUTE)
        assertEquals(SaveState.Invalid(TextProblem.TitleTooLong), saver.page.save)
        assertTrue(account.sent.isEmpty())
        assertNotNull(kept.read("lia", "ch4"))

        saver.type { it.copy(title = "Short") }
        wait(AFTER_THE_PAUSE)
        assertEquals("Short", account.title)
    }

    @Test
    fun anAccountThatCannotWriteSaysSoAndKeepsTheText() = runTest {
        val saver = openChapter()
        account.status = "not_active"
        saver.write("Not allowed today")
        wait(AFTER_THE_PAUSE)
        assertEquals(SaveState.NotActive, saver.page.save)
        assertEquals("Not allowed today", kept.read("lia", "ch4")?.words?.body)
    }

    @Test
    fun takingBackAChangeSendsNothing() = runTest {
        val saver = openChapter()
        saver.write("It rained. x")
        saver.write("It rained.")
        wait(AFTER_THE_PAUSE)
        assertTrue(account.sent.isEmpty())
        assertEquals(SaveState.Saved, saver.page.save)
    }

    @Test
    fun aKeptTextIsSentAsSoonAsTheAppOpensOnlineAndOnlyForItsOwnWriter() = runTest {
        val place = ChapterPlace("ch4", "under-the-lift", "Under the Lift", 4)
        kept.keep(KeptDraft("someone else", place, ChapterWords("T", "Not Lia's"), 3))
        desk().sendKeptDrafts()
        wait(A_MINUTE)
        assertTrue(account.sent.isEmpty())

        session.accountKey = "someone else"
        wait(A_MINUTE)
        assertEquals(listOf("Not Lia's"), account.sent)
        assertTrue(kept.of("someone else").isEmpty())
    }

    @Test
    fun aKeptTextInConflictWaitsForTheWriterInsteadOfAskingEveryMinute() = runTest {
        val place = ChapterPlace("ch4", "under-the-lift", "Under the Lift", 4)
        kept.keep(KeptDraft("lia", place, ChapterWords("T", "Old"), 1))
        desk().sendKeptDrafts()
        repeat(5) { wait(A_MINUTE) }
        assertEquals(1, account.reads)
        assertEquals("It rained.", account.body)
        assertEquals("Old", kept.read("lia", "ch4")?.words?.body)
    }
}
