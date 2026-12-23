package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import tech.ghemotoc.core.api.PictureStateAnswer
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.time.Clock
import kotlin.time.Duration
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Instant

/** Signs every file with a new number each time, so a test sees when one was signed again. */
private class CountingAddresses(private val problem: DataProblem? = null) : FileAddresses {
    var timesAsked = 0
    override suspend fun signed(bucket: String, path: String, life: Duration): DataResult<String> {
        timesAsked += 1
        if (problem != null) return DataResult.Failure(problem)
        return DataResult.Success("$bucket/$path#$timesAsked for $life")
    }
}

/** A clock the test moves by hand. */
private class HandClock : Clock {
    var time: Instant = Instant.fromEpochSeconds(1_000_000)
    override fun now(): Instant = time
}

private val visiblePicture = PictureStateAnswer(state = "visible", bucket = "chapter-images", path = "a/b.webp")

class PicturesTest {
    private val files = CountingAddresses()
    private val clock = HandClock()
    private val pictures = PictureRepository(files, clock)

    @Test
    fun aVisiblePictureComesWithASignedAddress() = runTest {
        val expected = PictureView.Shown("chapter-images/a/b.webp#1 for 30m", "chapter-images/a/b.webp")
        assertEquals(DataResult.Success(expected), pictures.view(visiblePicture))
    }

    @Test
    fun aPictureInItsCheckOrLeftOutShowsTheBox() = runTest {
        listOf(PictureStateAnswer("checking"), PictureStateAnswer("waiting_for_person"), null).forEach { picture ->
            assertEquals(DataResult.Success(PictureView.BeingChecked), pictures.view(picture))
        }
        assertEquals(0, files.timesAsked)
    }

    @Test
    fun aRemovedPictureIsNeverDrawnEvenWithAFile() = runTest {
        val removed = visiblePicture.copy(state = "removed")
        assertEquals(DataResult.Success(PictureView.Removed), pictures.view(removed))
        assertEquals(0, files.timesAsked)
    }

    @Test
    fun theSamePictureIsSignedOnceUntilItsAddressGetsOld() = runTest {
        pictures.view(visiblePicture)
        clock.time += 14.minutes
        pictures.view(visiblePicture)
        assertEquals(1, files.timesAsked)
        clock.time += 1.minutes
        pictures.view(visiblePicture)
        assertEquals(2, files.timesAsked)
    }

    @Test
    fun aClockMovedBackAsksAgain() = runTest {
        pictures.view(visiblePicture)
        clock.time -= 5.minutes
        pictures.view(visiblePicture)
        assertEquals(2, files.timesAsked)
    }

    @Test
    fun anAddressNeverOutlivesItsSignatureOnScreen() {
        // The oldest address a screen can hold: one kept to the last moment, then shown until the next ask.
        assertEquals(true, KEEP_ADDRESS_FOR + ASK_PICTURES_AGAIN < SIGNED_ADDRESS_LIFE)
    }

    @Test
    fun aFailureIsAskedAgainNextTime() = runTest {
        val offline = CountingAddresses(DataProblem.Offline)
        val repository = PictureRepository(offline, clock)
        repeat(2) { assertEquals(DataResult.Failure(DataProblem.Offline), repository.view(visiblePicture)) }
        assertEquals(2, offline.timesAsked)
    }

    @Test
    fun onlyTheNewestAnswersAreKept() = runTest {
        repeat(201) { number -> pictures.view(visiblePicture.copy(path = "$number.webp")) }
        pictures.view(visiblePicture.copy(path = "200.webp"))
        assertEquals(201, files.timesAsked)
        pictures.view(visiblePicture.copy(path = "0.webp"))
        assertEquals(202, files.timesAsked)
    }

    @Test
    fun anUploadedCoverComesWithASignedAddress() = runTest {
        val picture = """{"state":"visible","bucket":"covers","path":"a/b.webp"}"""
        val calls = DatabaseByName(mapOf("story_cover_picture" to picture))
        val cover = CoverRepository(calls, pictures, clock).uploadedCover("under-the-lift")
        val view = assertIs<PictureView.Shown>(assertIs<DataResult.Success<PictureView?>>(cover).value)
        assertEquals("covers/a/b.webp", view.fileKey)
    }

    @Test
    fun aStoryWithNoCoverThisReaderMaySeeAnswersNothing() = runTest {
        val calls = DatabaseByName(mapOf("story_cover_picture" to "null"))
        assertEquals(DataResult.Success(null), CoverRepository(calls, pictures, clock).uploadedCover("under-the-lift"))
        assertEquals(0, files.timesAsked)
    }
}
