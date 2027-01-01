/*
 * Tests how an earlier version of a chapter comes back while the chapter is open (S1-E16-40).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.async
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest

@OptIn(ExperimentalCoroutinesApi::class)
class ChapterRestoreTest {
    private val account = FakeWritingAccount()
    private val kept = KeptDrafts(MemoryDeviceStore())
    private val earlier = ChapterVersion("v1", "2026-12-01T18:00:00Z")

    private fun TestScope.openChapter(): ChapterSaver {
        val desk = WritingDesk(
            WritingRepository(account, account),
            kept,
            FakeWriterSession(),
            PublishingRepository(account, account),
            ChapterHistoryRepository(account, account),
            account,
            backgroundScope,
        )
        return desk.open("ch4").also { runCurrent() }
    }

    private val ChapterSaver.page get() = assertIs<ChapterSheet.Open>(sheet.value)

    @Test
    fun anEarlierVersionTakesThePlaceOfTheDraft() = runTest {
        val saver = openChapter()
        val before = saver.page.edition
        val answer = saver.restore(earlier, "Snow")
        assertEquals(RestoreAnswer.Restored(4, "It snowed."), answer)
        assertEquals(ChapterWords("Snow", "It snowed."), saver.page.words)
        assertEquals(SaveState.Saved, saver.page.save)
        assertEquals(before + 1, saver.page.edition)
        assertEquals("2026-12-01T18:00:00Z", saver.page.broughtBack)
    }

    @Test
    fun theLineAboutTheVersionGoesOnceTheWriterTypes() = runTest {
        val saver = openChapter()
        saver.restore(earlier, "Snow")
        saver.type { it.copy(body = "It snowed all night.") }
        assertNull(saver.page.broughtBack)
    }

    @Test
    fun theWordsOnScreenAreSavedBeforeAnEarlierVersionComesBack() = runTest {
        val saver = openChapter()
        saver.type { it.copy(body = "It rained all night.") }
        assertIs<RestoreAnswer.Restored>(saver.restore(earlier, "Snow"))
        assertEquals(listOf("It rained all night."), account.sent)
        assertEquals("It snowed.", account.body)
        assertNull(kept.read("lia", "ch4"))
    }

    @Test
    fun withoutAConnectionTheWordsStayAndNothingComesBack() = runTest {
        val saver = openChapter()
        account.problem = DataProblem.Offline
        saver.type { it.copy(body = "Not in the account yet.") }
        assertEquals(RestoreAnswer.NotSaved, saver.restore(earlier, "Snow"))
        assertEquals("Not in the account yet.", saver.page.words.body)
        assertEquals("Not in the account yet.", kept.read("lia", "ch4")?.words?.body)
    }

    @Test
    fun aChapterSavedOnAnotherDeviceMeanwhileStaysAsItIs() = runTest {
        val saver = openChapter()
        account.version = 9
        assertEquals(RestoreAnswer.Conflict, saver.restore(earlier, "Snow"))
        assertEquals("It rained.", saver.page.words.body)
        assertEquals("It rained.", account.body)
    }

    @Test
    fun typingAfterwardsGoesOnFromTheRestoredVersion() = runTest {
        val saver = openChapter()
        saver.restore(earlier, "Snow")
        saver.type { it.copy(body = "It snowed all night.") }
        val saved = async { saver.saveAndWait() }
        assertEquals("It snowed all night.", saved.await()?.body)
        assertEquals(5, account.version)
    }

    @Test
    fun everyOtherAnswerChangesNothing() = runTest {
        val saver = openChapter()
        val answers = mapOf(
            "not_active" to RestoreAnswer.NotActive,
            "not_found" to RestoreAnswer.NotFound,
            "no_boxes" to RestoreAnswer.NoFields,
            "something new" to RestoreAnswer.Failed,
        )
        for ((status, answer) in answers) {
            account.restoreStatus = status
            assertEquals(answer, saver.restore(earlier, "Snow"))
        }
        assertEquals("It rained.", saver.page.words.body)
        assertEquals(0, saver.page.edition)
    }
}
