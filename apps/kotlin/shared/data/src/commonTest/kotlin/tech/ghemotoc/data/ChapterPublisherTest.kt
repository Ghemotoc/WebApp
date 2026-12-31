/*
 * Tests publishing from the editor (S1-E16-14): the text is saved first, the database's answers
 * have their messages, and a lost answer is never shown as a failure when the chapter went out.
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.async
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Instant

@OptIn(ExperimentalCoroutinesApi::class)
class ChapterPublisherTest {
    private val writing = FakeWritingAccount()
    private val chapter = FakePublishing(writing)
    private lateinit var saver: ChapterSaver
    private val tomorrow = Instant.parse("2026-12-24T17:00:00Z")

    private suspend fun TestScope.openPublisher(): ChapterPublisher {
        val desk = WritingDesk(
            WritingRepository(writing, writing),
            KeptDrafts(MemoryDeviceStore()),
            FakeWriterSession(),
            PublishingRepository(chapter, chapter),
            ChapterHistoryRepository(writing, writing),
            chapter,
            backgroundScope,
        )
        saver = desk.open("ch4")
        runCurrent()
        return desk.publisher(saver).also { it.load() }
    }

    private fun write(body: String) = saver.type { it.copy(body = body) }

    private val ChapterPublisher.open get() = assertIs<PublishingPage.Open>(page.value)

    @Test
    fun theScreenKnowsWhereTheChapterStandsAndWhoHears() = runTest {
        chapter.visibility = "private"
        val standing = openPublisher().open.chapter
        assertEquals(ChapterStage.Draft, standing.stage)
        assertTrue(standing.isStoryPrivate)
        assertEquals(12, standing.followersToTell)
        assertEquals(4, standing.last?.number)
    }

    @Test
    fun aChapterCanGoOutWhenTheMarkAndTheFollowersCannotBeRead() = runTest {
        chapter.hasNoExtras = true
        val publisher = openPublisher()
        assertNull(publisher.open.chapter.last)
        assertNull(publisher.open.chapter.followersToTell)
        assertTrue(publisher.run(PublishStep.Publish()))
    }

    @Test
    fun aChapterThatCannotBeReadSaysWhyAndCanBeTriedAgain() = runTest {
        chapter.problem = DataProblem.Offline
        val publisher = openPublisher()
        assertEquals(DataProblem.Offline, assertIs<PublishingPage.Problem>(publisher.page.value).problem)
        assertFalse(publisher.run(PublishStep.Publish()))
        chapter.problem = null
        publisher.load()
        assertEquals(ChapterStage.Draft, publisher.open.chapter.stage)
    }

    @Test
    fun wordsTypedAMomentAgoAreSavedBeforeTheyGoOut() = runTest {
        val publisher = openPublisher()
        write("It rained all night.")
        assertTrue(publisher.run(PublishStep.Publish(asLast = true, tellFollowers = false)))
        assertEquals("It rained all night.", chapter.publishedBody)
        assertEquals(ChapterStage.Published, publisher.open.chapter.stage)
        val (name, sent) = chapter.steps.single()
        assertEquals("publish_chapter", name)
        assertEquals("true", sent["as_last"].toString())
        assertEquals("false", sent["tell_followers"].toString())
    }

    @Test
    fun nothingGoesOutWhenTheTextIsNotInTheAccount() = runTest {
        val publisher = openPublisher()
        writing.problem = DataProblem.Offline
        write("It rained all night.")
        assertFalse(publisher.run(PublishStep.Publish()))
        assertEquals(PublishProblem.NotSaved, publisher.open.problem)
        assertTrue(chapter.steps.isEmpty())
        // Back online: pressing again saves at once and publishes, without waiting for the retry.
        writing.problem = null
        assertTrue(publisher.run(PublishStep.Publish()))
        assertEquals("It rained all night.", chapter.publishedBody)
        assertNull(publisher.open.problem)
    }

    @Test
    fun nothingGoesOutWhileTheWriterHasTwoTextsToChooseFrom() = runTest {
        val publisher = openPublisher()
        writing.version = 7
        writing.body = "Typed on the laptop."
        write("Typed on the phone.")
        assertFalse(publisher.run(PublishStep.Publish()))
        assertEquals(PublishProblem.NotSaved, publisher.open.problem)
        assertTrue(chapter.steps.isEmpty())
    }

    @Test
    fun aSaveThatNeverEndsCountsAsNotSaved() = runTest {
        val publisher = openPublisher()
        writing.delayInMillis = 120_000
        write("It rained all night.")
        assertFalse(publisher.run(PublishStep.Publish()))
        assertEquals(PublishProblem.NotSaved, publisher.open.problem)
    }

    @Test
    fun anAccountThatCannotWriteAnEmptyTextAndARecipeAreRefusedBeforeTheCall() = runTest {
        val publisher = openPublisher()
        write("  \n")
        assertFalse(publisher.run(PublishStep.Publish()))
        assertEquals(PublishProblem.Empty, publisher.open.problem)
        writing.status = "not_active"
        write("Words")
        assertFalse(publisher.run(PublishStep.Publish()))
        assertEquals(PublishProblem.NotActive, publisher.open.problem)
        chapter.layout = "recipe"
        publisher.load()
        assertFalse(publisher.run(PublishStep.Schedule(tomorrow)))
        assertEquals(PublishProblem.OnTheWebsite, publisher.open.problem)
        assertTrue(chapter.steps.isEmpty())
    }

    @Test
    fun everyRefusalOfTheDatabaseHasItsOwnMessage() = runTest {
        val publisher = openPublisher()
        val messages = mapOf(
            "not_active" to PublishProblem.NotActive,
            "empty" to PublishProblem.Empty,
            "bad_time" to PublishProblem.BadTime,
            "original_not_published" to PublishProblem.OriginalNotPublished,
            "not_last" to PublishProblem.NotLast,
            "adult_needs_18" to PublishProblem.AdultNeeds18,
            "not_found" to PublishProblem.Failed,
            "a_newer_word" to PublishProblem.Failed,
        )
        messages.forEach { (outcome, message) ->
            chapter.refusal = outcome
            assertFalse(publisher.run(PublishStep.Schedule(tomorrow)), outcome)
            assertEquals(message, publisher.open.problem, outcome)
            assertEquals(ChapterStage.Draft, publisher.open.chapter.stage)
        }
    }

    @Test
    fun aChapterIsScheduledMarkedLastTakenBackPublishedUpdatedAndUnpublished() = runTest {
        val publisher = openPublisher()
        assertTrue(publisher.run(PublishStep.Schedule(tomorrow)))
        assertEquals(tomorrow, publisher.open.chapter.scheduledFor)
        assertTrue(publisher.run(PublishStep.MarkLast(true)))
        assertEquals(true, publisher.open.chapter.last?.isLast)
        assertTrue(publisher.run(PublishStep.CancelSchedule))
        assertEquals(ChapterStage.Draft, publisher.open.chapter.stage)
        assertTrue(publisher.run(PublishStep.Publish()))
        write("A better first line.")
        assertTrue(publisher.run(PublishStep.Update))
        assertEquals("A better first line.", chapter.publishedBody)
        assertTrue(publisher.run(PublishStep.Unpublish))
        assertEquals(ChapterStage.Draft, publisher.open.chapter.stage)
    }

    @Test
    fun takingAChapterBackWorksWhileATextWaitsOnThePhone() = runTest {
        chapter.status = "published"
        val publisher = openPublisher()
        writing.problem = DataProblem.Offline
        write("Half a sentence")
        assertTrue(publisher.run(PublishStep.Unpublish))
    }

    @Test
    fun aLostAnswerIsNotAFailureWhenTheStepWentThrough() = runTest {
        val publisher = openPublisher()
        listOf(
            PublishStep.Schedule(tomorrow),
            PublishStep.MarkLast(true),
            PublishStep.CancelSchedule,
            PublishStep.Publish(),
            PublishStep.Unpublish,
        ).forEach { step ->
            chapter.losesTheNextAnswer = true
            assertTrue(publisher.run(step), step.toString())
            assertNull(publisher.open.problem)
        }
    }

    @Test
    fun aStepThatNeverArrivedIsAFailureAndCanBeTriedAgain() = runTest {
        val publisher = openPublisher()
        chapter.problem = DataProblem.Offline
        assertFalse(publisher.run(PublishStep.Publish()))
        assertEquals(PublishProblem.Failed, publisher.open.problem)
        assertEquals(ChapterStage.Draft, publisher.open.chapter.stage)
        chapter.problem = null
        assertTrue(publisher.run(PublishStep.Publish()))
    }

    @Test
    fun aSecondPressWhileAStepIsOnItsWayDoesNothing() = runTest {
        val publisher = openPublisher()
        chapter.delayInMillis = 1_000
        val first = async { publisher.run(PublishStep.Publish()) }
        advanceTimeBy(200)
        assertTrue(publisher.open.isBusy)
        launch { assertFalse(publisher.run(PublishStep.Publish())) }
        assertTrue(first.await())
        assertFalse(publisher.open.isBusy)
        assertEquals(1, chapter.steps.size)
    }
}
