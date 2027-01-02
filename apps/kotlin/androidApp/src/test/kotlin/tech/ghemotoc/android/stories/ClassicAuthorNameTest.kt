/* The words that stand in for a classic's unknown author (S1-E18-29); the website's own cases. */
package tech.ghemotoc.android.stories

import android.app.Application
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlinx.serialization.json.JsonObject
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.android.components.closeForGood
import tech.ghemotoc.ui.stories.StoryWriterAnswer
import tech.ghemotoc.ui.stories.authorDescription

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = Application::class)
class ClassicAuthorNameTest {
    /** The writer's name as a page draws it. */
    private fun nameOnPage(writer: StoryWriterAnswer): String {
        var name = ""
        val page = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        page.get().setContent { name = writer.shownName }
        shadowOf(Looper.getMainLooper()).idle()
        page.closeForGood()
        return name
    }

    @Test
    @Config(qualifiers = "sv")
    fun `a classic's unknown author is in Swedish on a Swedish phone`() {
        val classic = StoryWriterAnswer("klassiker", "Traditional (Swedish)", classicAuthor = JsonObject(emptyMap()))
        assertEquals("Traditionell (svenska)", nameOnPage(classic))
    }

    @Test
    fun `a classic's unknown author stays as it is in English`() {
        val classic = StoryWriterAnswer("classics", "Traditional (Swedish)", classicAuthor = JsonObject(emptyMap()))
        assertEquals("Traditional (Swedish)", nameOnPage(classic))
    }

    @Test
    @Config(qualifiers = "sv")
    fun `a member who calls themselves Anonymous keeps the name`() {
        assertEquals("Anonymous", nameOnPage(StoryWriterAnswer("lia", "Anonymous")))
    }

    @Test
    fun `a description is not a name`() {
        for (name in listOf("Hindu scripture", "Anonymous", "Bahá’í scripture", "Bahá'í scripture")) {
            assertNotNull(authorDescription(name), name)
        }
    }

    @Test
    fun `the language in brackets is found by its English name`() {
        assertEquals("sv", authorDescription("Traditional (Swedish)")?.languageCode)
        assertEquals("pl", authorDescription("Traditional (Polish)")?.languageCode)
    }

    @Test
    fun `brackets that hold an English note are left out`() {
        val description = assertNotNull(authorDescription("Buddhist scripture (Pali Canon)"))
        assertNull(description.languageCode)
    }

    @Test
    fun `a real name is never changed`() {
        for (name in listOf("Selma Lagerlöf", "Mihai Eminescu", "Homer (attributed)", "")) {
            assertNull(authorDescription(name), name)
        }
    }
}
