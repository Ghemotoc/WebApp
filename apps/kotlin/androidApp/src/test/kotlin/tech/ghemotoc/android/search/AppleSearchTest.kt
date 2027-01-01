/*
 * Apple's own search field on an iPhone and our Search page (S1-E16-65): what they tell each other, and
 * that the page then draws no second field.
 * Who calls it: the test run. What it calls next: AppleSearch and the top of the Search page.
 */
package tech.ghemotoc.android.search

import android.app.Application
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onGloballyPositioned
import java.time.Duration
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.search.AppleSearch
import tech.ghemotoc.ui.search.LONGEST_TERM
import tech.ghemotoc.ui.search.LocalAppleSearch
import tech.ghemotoc.ui.search.SearchFieldActions
import tech.ghemotoc.ui.search.SearchFieldWords
import tech.ghemotoc.ui.search.SearchHead
import tech.ghemotoc.ui.theme.GhemotocTheme

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = Application::class)
class AppleSearchTest {
    private val page = Robolectric.buildActivity(ComponentActivity::class.java).setup()
    private val typed = mutableListOf<String>()
    private var searches = 0
    private val actions = SearchFieldActions(type = { typed += it }, search = { searches++ }, clear = {})
    private val field = AppleSearch()

    /** How high the top of the Search page is. */
    private fun headHeight(appleSearch: AppleSearch?, isTooShort: Boolean = false): Int {
        var height = -1
        page.get().setContent {
            GhemotocTheme {
                CompositionLocalProvider(LocalAppleSearch provides appleSearch, LocalDrawsBackButton provides false) {
                    Box(Modifier.onGloballyPositioned { height = it.size.height }) {
                        SearchHead(SearchFieldWords("Search", "Stories, writers", "Two letters or more"), "", isTooShort, actions)
                    }
                }
            }
        }
        // The new page is measured in the next frames, so a few of them pass.
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))
        return height
    }

    @AfterTest
    fun closePage() {
        page.close()
    }

    @Test
    fun `typing tells the page the words and searches nothing until search is pressed`() {
        field.connect("Stories, writers", actions)
        field.type("gho")
        field.type("ghost")
        assertEquals(listOf("gho", "ghost"), typed)
        assertEquals(0, searches)
        field.search()
        assertEquals(1, searches)
    }

    @Test
    fun `the page hears nothing when iOS repeats the same words`() {
        field.connect("Stories, writers", actions)
        field.type("ghost")
        field.type("ghost")
        field.started("ghost")
        field.type("ghost")
        assertEquals(listOf("ghost"), typed)
    }

    @Test
    fun `closing the field empties it, and the page shows its first page again`() {
        field.connect("Stories, writers", actions)
        field.started("ghost")
        field.type("")
        assertEquals(listOf(""), typed)
    }

    @Test
    fun `the field keeps as many letters as our own field`() {
        assertEquals(LONGEST_TERM, field.type("a".repeat(LONGEST_TERM + 5)).length)
    }

    @Test
    fun `a tap on the same recent search twice writes it into the field twice`() {
        field.started("ghost")
        val first = field.shown.started
        field.started("ghost")
        assertEquals("ghost", field.shown.started?.text)
        assertTrue(field.shown.started != first)
    }

    @Test
    fun `with Apple's field the page draws none of its own and only says what is wrong`() {
        assertTrue(headHeight(appleSearch = null) > 0)
        assertEquals(0, headHeight(field))
        assertEquals("Stories, writers", field.shown.example)
        assertTrue(headHeight(field, isTooShort = true) > 0)
    }
}
