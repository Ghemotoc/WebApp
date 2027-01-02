/* A page's title and buttons stand in Apple's own bar on iPhone and iPad (S1-E16-56). */
package tech.ghemotoc.android.components

import android.app.Application
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.ui.components.BarLink
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.headTop
import tech.ghemotoc.ui.navigation.AppleBar
import tech.ghemotoc.ui.navigation.AppleBarButton
import tech.ghemotoc.ui.navigation.AppleBarTitle
import tech.ghemotoc.ui.navigation.LocalAppleBar
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTheme

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = Application::class)
class AppleBarTest {
    private val bar = AppleBar()
    private val page = Robolectric.buildActivity(ComponentActivity::class.java).setup()

    /** Draws a page whose bar belongs to Apple. */
    private fun draw(content: @Composable () -> Unit) {
        page.get().setContent { GhemotocTheme { CompositionLocalProvider(LocalAppleBar provides bar, content = content) } }
        shadowOf(Looper.getMainLooper()).idle()
    }

    @AfterTest
    fun closePage() {
        page.closeForGood()
    }

    @Test
    fun `the title and the line under it go into Apple's bar in the story's language`() {
        draw { ScreenTopBar("Le Horla", subtitle = "Guy de Maupassant", titleLanguage = "fr") }
        assertEquals("Le Horla", bar.title?.text)
        assertEquals("Guy de Maupassant", bar.title?.subtitle)
        assertEquals("fr", bar.title?.language)
    }

    @Test
    fun `the buttons go into Apple's bar in the page's order with their icons`() {
        draw {
            ScreenTopBar("Forest Ghosts") {
                IconButton(GhemotocIcons.Share, "Share", {})
                BarLink("Edit") {}
            }
        }
        assertEquals(listOf("Share", "Edit"), bar.buttons.map { it.spokenName })
        assertEquals(listOf("share", null), bar.buttons.map { it.icon })
    }

    @Test
    fun `a button that comes later still stands where the page puts it`() {
        bar.put(button(1, "Edit")) {}
        bar.startsAt(1, 300f)
        bar.put(button(2, "Share")) {}
        bar.startsAt(2, 299f)
        assertEquals(listOf("Share", "Edit"), bar.buttons.map { it.spokenName })
    }

    @Test
    fun `a press does what the page says now and nothing while the last one is being answered`() {
        val presses = mutableListOf<String>()
        bar.put(button(1, "New chapter")) { presses += "before" }
        bar.put(button(1, "New chapter")) { presses += "now" }
        bar.press(1)
        bar.put(button(1, "New chapter", isResting = true)) { presses += "resting" }
        bar.press(1)
        assertEquals(listOf("now"), presses)
    }

    @Test
    fun `a button that is gone does nothing`() {
        var presses = 0
        bar.put(button(1, "Edit")) { presses++ }
        bar.remove(1)
        bar.press(1)
        assertEquals(emptyList(), bar.buttons)
        assertEquals(0, presses)
    }

    @Test
    fun `the next title stays when the one before it goes away`() {
        val loading = Any()
        val ready = Any()
        bar.show(loading, titled("Story"))
        bar.show(ready, titled("Forest Ghosts"))
        bar.takeAway(loading)
        assertEquals("Forest Ghosts", bar.title?.text)
        bar.takeAway(ready)
        assertNull(bar.title)
    }

    private fun button(place: Int, name: String, isResting: Boolean = false) =
        AppleBarButton(place, icon = null, words = name, spokenName = name, isMain = false, isResting = isResting)

    private fun titled(text: String) = AppleBarTitle(text, subtitle = null, language = null, isInButtonLetters = false)

    @Test
    fun `a colored head keeps its cover off Apple's bar and adds no room under its own`() {
        val rooms = mutableMapOf<String, Dp>()
        draw {
            rooms["wanted"] = GhemotocSpace.headFoot
            rooms["under Apple's bar"] = headTop()
            CompositionLocalProvider(LocalAppleBar provides null) { rooms["under its own"] = headTop() }
        }
        assertEquals(rooms["wanted"], rooms["under Apple's bar"])
        assertEquals(0.dp, rooms["under its own"])
    }
}
