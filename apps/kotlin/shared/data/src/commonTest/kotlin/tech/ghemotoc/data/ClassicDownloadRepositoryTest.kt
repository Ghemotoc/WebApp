/*
 * Checks the question about a download and the reading of its chapters (S1-E16-32).
 * Who calls it: ./gradlew :shared:data:jvmTest.
 * What it calls next: ClassicDownloadRepository and readWholeChapters() with prepared answers.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.delay
import kotlinx.coroutines.test.currentTime
import kotlinx.coroutines.test.runTest
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue

/** A chapter with its text, or with [more] fields of get_chapter(). */
private fun chapter(code: String, body: String = "Rain.", more: String = ""): ChapterAnswer = DataJson.decodeFromString(
    ChapterAnswer.serializer(),
    """{"story":{"slug":"lamp","title":"The Lamp","language_code":"en","writer":{"display_name":"Ana","handle":"ana"}},
        "id":"$code","code":"$code","title":"","number":1,"total":3,"minutes_to_read":1,"needs_sign_in":false,
        "is_teaser":false,"text_continues":false,"body":"$body"$more}""",
)

/** The answer that opens [chapter]. */
private fun opened(chapter: ChapterAnswer) = DataResult.Success(ChapterReading.Open(chapter))

class ClassicDownloadRepositoryTest {
    @Test
    fun aBookThatMayBeDownloadedHasItsFacts() = runTest {
        val json = """{"version":"v1","page_text":"cc_by_sa","source_title":"The Lamp","source_url":"https://source.example",
            "licence_name":"CC BY-SA 4.0","licence_url":"https://licence.example",
            "author":{"name":"Ana Lind","is_collection":false},"is_translation":true,"original_language":"sv",
            "translator_name":"Ion Berg","first_published_year":1862,"a_field_from_next_year":1}"""
        val calls = FakeDatabaseCalls(json)
        val facts = assertIs<DataResult.Success<ClassicDownloadAnswer?>>(ClassicDownloadRepository(calls).facts("lamp")).value

        assertEquals(listOf("classic_download"), calls.names)
        assertEquals(ClassicDownloadAnswer.PageText.CC_BY_SA, facts?.pageText)
        assertEquals(1862, facts?.firstPublishedYear)
    }

    @Test
    fun aBookThatMayNotBeDownloadedHasNone() = runTest {
        assertEquals(DataResult.Success(null), ClassicDownloadRepository(FakeDatabaseCalls("null")).facts("lamp"))
    }

    @Test
    fun aDownloadIsNeverCountedAsARead() = runTest {
        val calls = FakeDatabaseCalls("null")
        ClassicDownloadRepository(calls).chapters("lamp", listOf("one")) { }
        assertFalse("record_chapter_read" in calls.names)
    }

    @Test
    fun chaptersComeInOrderFourAtOnce() = runTest {
        val codes = (1..9).map { "c$it" }
        var reading = 0
        var mostAtOnce = 0
        val arrived = mutableListOf<Int>()
        val answer = readWholeChapters(
            codes,
            read = { code ->
                mostAtOnce = maxOf(mostAtOnce, ++reading)
                // The first ones take longest, so they arrive out of order.
                delay(100L - 10 * code.drop(1).toInt())
                reading--
                opened(chapter(code))
            },
            onArrived = arrived::add,
        )
        assertEquals(codes, assertIs<WholeChapters.Arrived>(answer).chapters.map { it.code })
        assertEquals((1..9).toList(), arrived)
        assertEquals(4, mostAtOnce)
    }

    @Test
    fun aDroppedConnectionGetsOneMoreTry() = runTest {
        var tries = 0
        val answer = readWholeChapters(
            listOf("one"),
            read = { if (++tries == 1) DataResult.Failure(DataProblem.Offline) else opened(chapter(it)) },
            onArrived = { },
        )
        assertIs<WholeChapters.Arrived>(answer)
        assertTrue(currentTime >= 1_500)
    }

    @Test
    fun oneMissingChapterStopsTheOthersAndSaysWhich() = runTest {
        val asked = mutableListOf<String>()
        val answer = readWholeChapters(
            (1..20).map { "c$it" },
            read = { code ->
                asked.add(code)
                delay(10)
                if (code == "c2") DataResult.Failure(DataProblem.NotFound) else opened(chapter(code))
            },
            onArrived = { },
        )
        assertEquals(WholeChapters.StoppedAt(2, DataProblem.NotFound), answer)
        assertTrue(asked.size < 20)
    }

    @Test
    fun aShortenedOrEmptyChapterIsNoChapter() = runTest {
        val notWhole = listOf(
            chapter("one").copy(isTeaser = true),
            chapter("one", more = ""","app_only":true"""),
            chapter("one", more = ""","mature_gate":"needs_confirmation""""),
            chapter("one", body = " "),
        )
        for (chapter in notWhole) {
            val answer = readWholeChapters(listOf("one"), read = { opened(chapter) }, onArrived = { })
            assertEquals(WholeChapters.StoppedAt(1, problem = null), answer)
        }
    }
}
