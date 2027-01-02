/* The interface texts the team changed after the app was made (S1-E16-115). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.time.Duration.Companion.minutes
import kotlin.time.TestTimeSource
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonPrimitive

class TeamTextsTest {
    private val clock = TestTimeSource()
    private val device = MemoryDeviceStore()

    @Test
    fun theChangedTextsOfTheLanguageAreReadAndAskedForAgainAfterFiveMinutes() = runTest {
        val calls = FakeDatabaseCalls("""[{"text_key":"common:nav.help","text":"Help us"},{"text_key":"common:nav.home","text":null}]""")
        val texts = TeamTexts(calls, device, clock)
        assertEquals(mapOf("common:nav.help" to "Help us"), texts.refresh("ro", "v1") { it })
        assertEquals("ro", calls.sentArgs.single()?.get("wanted_locale")?.jsonPrimitive?.content)
        assertNull(texts.refresh("ro", "v1") { it })
        clock += 5.minutes
        assertEquals(1, texts.refresh("ro", "v1") { it }?.size)
        assertEquals(1, texts.refresh("en", "v1") { it }?.size)
        assertEquals(3, calls.names.size)
    }

    @Test
    fun aFailedReadGivesNothingNewAndIsTriedAgainTheNextTime() = runTest {
        val calls = FakeDatabaseCalls(problem = DataProblem.Offline)
        val texts = TeamTexts(calls, device, clock)
        assertNull(texts.refresh("en", "v1") { it })
        assertNull(texts.refresh("en", "v1") { it })
        assertEquals(2, calls.names.size)
    }

    @Test
    fun keptTextsComeBackForTheirLanguageAndVersionOnly() = runTest {
        val texts = TeamTexts(FakeDatabaseCalls("""[{"text_key":"common:nav.help","text":"Help us"}]"""), device, clock)
        texts.refresh("en", "v1") { mapOf("common__nav__help" to "Help us") }
        assertEquals(mapOf("common__nav__help" to "Help us"), texts.kept("en", "v1"))
        assertEquals(emptyMap(), texts.kept("ro", "v1"))
        assertEquals(emptyMap(), texts.kept("en", "v2"))
        clock += 5.minutes
        texts.refresh("en", "v1") { emptyMap() }
        assertEquals(emptyMap(), texts.kept("en", "v1"))
    }

    @Test
    fun aReadThatIsCutShortIsAskedAgain() = runTest {
        val calls = FakeDatabaseCalls("[]")
        val texts = TeamTexts(calls, device, clock)
        runCatching { texts.refresh("en", "v1") { error("the page closed") } }
        assertEquals(emptyMap(), texts.refresh("en", "v1") { it })
        assertEquals(2, calls.names.size)
    }

    @Test
    fun aBrokenKeptTextIsReadAsNone() {
        device.write("team-texts-en", "not json")
        assertEquals(emptyMap(), TeamTexts(FakeDatabaseCalls(), device, clock).kept("en", "v1"))
    }
}
