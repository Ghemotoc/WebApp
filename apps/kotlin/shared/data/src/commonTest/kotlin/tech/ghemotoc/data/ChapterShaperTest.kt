/*
 * Tests changing a chapter's layout, kind, line numbers, alignment and cast: what is sent, and what
 * the open page knows afterwards (S1-E16-43).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.api.CastMember

@OptIn(ExperimentalCoroutinesApi::class)
class ChapterShaperTest {
    private val account = FakeWritingAccount()
    private lateinit var saver: ChapterSaver

    private fun TestScope.openShaper(): ChapterShaper {
        val desk = WritingDesk(
            WritingRepository(account, account),
            KeptDrafts(MemoryDeviceStore()),
            FakeWriterSession(),
            PublishingRepository(account, account),
            ChapterHistoryRepository(account, account),
            account,
            backgroundScope,
        )
        saver = desk.open("ch4")
        runCurrent()
        return desk.shaper(saver)
    }

    private val page get() = assertIs<ChapterSheet.Open>(saver.sheet.value)

    @Test
    fun aNewLayoutIsSetAfterTheWordsAreSavedAndThePageStartsAgainFromThem() = runTest {
        val shaper = openShaper()
        saver.type { it.copy(body = "MARA: Hello.") }
        assertTrue(shaper.setLayout("play"))
        assertEquals(listOf("MARA: Hello."), account.sent)
        assertEquals("set_chapter_layout", account.changes.single().first)
        assertEquals("play", page.place.layout)
        assertEquals("MARA: Hello.", page.words.body)
        assertEquals(1, page.edition)
    }

    @Test
    fun wordsThatCannotBeSavedKeepTheirLayout() = runTest {
        val shaper = openShaper()
        saver.type { it.copy(body = "New words") }
        account.problem = DataProblem.Offline
        assertFalse(shaper.setLayout("poem"))
        assertTrue(account.changes.isEmpty())
        assertEquals("prose", page.place.layout)
        assertEquals("New words", page.words.body)
    }

    @Test
    fun aRefusedLayoutChangesNothing() = runTest {
        val shaper = openShaper()
        account.changeAnswer = "not_allowed"
        assertFalse(shaper.setLayout("play"))
        assertEquals("prose", page.place.layout)
        assertEquals(0, page.edition)
    }

    @Test
    fun aPrologueIsNumberedAmongProloguesAndTheTypingGoesOn() = runTest {
        val shaper = openShaper()
        assertEquals(4, page.place.number)
        saver.type { it.copy(body = "Not saved yet") }
        assertTrue(shaper.setKind("prologue"))
        assertEquals("prologue", page.place.kind)
        assertEquals(1, page.place.number)
        assertEquals("Not saved yet", page.words.body)
        assertEquals(0, page.edition)
    }

    @Test
    fun aPoemsLineNumbersAndAlignmentAreSentAndShown() = runTest {
        val shaper = openShaper()
        assertTrue(shaper.setLineNumbers(true))
        assertTrue(shaper.setPoemAlignment(POEM_CENTRED))
        assertEquals(listOf("set_chapter_line_numbers", "set_chapter_poem_alignment"), account.changes.map { it.first })
        assertEquals("centre", account.changes.last().second.getValue("alignment").jsonPrimitive.content)
        assertTrue(page.place.hasLineNumbers)
        assertEquals("centre", page.place.poemAlignment)
    }

    @Test
    fun aCastIsReadFromTheStoryAndSentWhole() = runTest {
        account.cast = """[{"name":"MARA","note":"the porter"},{"name":"IOAN","note":""},7]"""
        val shaper = openShaper()
        assertEquals(listOf("MARA", "IOAN"), page.place.cast.map { it.name })
        val cast = listOf(CastMember(name = "MARA", note = "the night porter"))
        assertTrue(shaper.setCast(cast))
        val sent = account.changes.single().second
        assertEquals("under-the-lift", sent.getValue("story_slug").jsonPrimitive.content)
        assertEquals("the night porter", sent.getValue("cast_list").jsonArray[0].jsonObject.getValue("note").jsonPrimitive.content)
        assertEquals(cast, page.place.cast)
    }

    @Test
    fun aRefusedCastKeepsTheOldOne() = runTest {
        val shaper = openShaper()
        account.changeAnswer = "duplicate_name"
        assertFalse(shaper.setCast(listOf(CastMember("MARA", ""), CastMember("MARA", ""))))
        assertTrue(page.place.cast.isEmpty())
    }
}
