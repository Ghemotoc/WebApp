/* The signed country each database question carries (S1-E16-61), with the website's own times. */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.delay
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.currentTime
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest

private const val MINUTE = 60_000L

@OptIn(ExperimentalCoroutinesApi::class)
class ReaderCountryTest {
    /** The website: counts the asks, answers "signed-1", "signed-2"… after [takes], or nothing while [isDown]. */
    private class Website(var takes: Long = 0, var isDown: Boolean = false) : ConnectionSource {
        var asks = 0

        override suspend fun read(): SignUpConnection {
            val number = ++asks
            delay(takes)
            return if (isDown) SignUpConnection() else SignUpConnection(country = "SE", token = "signed-$number")
        }
    }

    private fun TestScope.country(website: Website) = ReaderCountry(website, backgroundScope) { currentTime }

    @Test
    fun manyQuestionsAtOnceAskTheWebsiteOnce() = runTest {
        val website = Website()
        val country = country(website)
        country.start()
        repeat(3) { assertEquals("signed-1", country.token()) }
        assertEquals(1, website.asks)
    }

    @Test
    fun aQuestionWaitsOnlyAMomentForTheFirstCountry() = runTest {
        val country = country(Website(takes = 3_000))
        assertNull(country.token())
        assertEquals(400, currentTime)
        advanceTimeBy(3_000)
        assertEquals("signed-1", country.token())
    }

    @Test
    fun afterTwentyMinutesTheOldOneStillGoesWhileANewOneComes() = runTest {
        val country = country(Website())
        country.token()
        advanceTimeBy(21 * MINUTE)
        assertEquals("signed-1", country.token())
        runCurrent()
        assertEquals("signed-2", country.token())
    }

    @Test
    fun aCountryOlderThanAnHourIsNeverSent() = runTest {
        val website = Website()
        val country = country(website)
        country.token()
        website.isDown = true
        advanceTimeBy(61 * MINUTE)
        assertNull(country.token())
    }

    @Test
    fun withoutAConnectionItAsksOnceAMinuteAndKeepsWhatItHad() = runTest {
        val website = Website()
        val country = country(website)
        country.token()
        website.isDown = true
        advanceTimeBy(21 * MINUTE)
        repeat(5) {
            assertEquals("signed-1", country.token())
            runCurrent()
        }
        assertEquals(2, website.asks)
        advanceTimeBy(2 * MINUTE)
        country.token()
        runCurrent()
        assertEquals(3, website.asks)
    }

    @Test
    fun aFreshCountryReplacesTheOneThereWas() = runTest {
        val country = country(Website())
        country.token()
        assertTrue(country.fresh())
        assertEquals("signed-2", country.token())
    }

    @Test
    fun aFreshCountryIsWaitedForFiveSecondsAtMostAndStillKept() = runTest {
        val country = country(Website(takes = 8_000))
        assertFalse(country.fresh())
        assertEquals(5_000, currentTime)
        advanceTimeBy(4_000)
        assertEquals("signed-1", country.token())
    }
}
