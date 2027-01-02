/*
 * An iPad with its menu closed: the places have no empty row under Apple's tabs, and the first line of
 * a page stands close to its title (S1-E16-68, rule 25 of the quiet frame).
 * Who calls it: the test run. What it calls next: the shared bars and lists, with Apple's bar handed in.
 */
package tech.ghemotoc.android.components

import android.app.Application
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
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
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageTitle
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.sentenceUnderAppleTitle
import tech.ghemotoc.ui.inbox.InboxButton
import tech.ghemotoc.ui.navigation.AppleBar
import tech.ghemotoc.ui.navigation.LocalAppleBar
import tech.ghemotoc.ui.navigation.LocalIsMenuPage
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocTheme

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = Application::class)
class TabsOnTopTest {
    private val bar = AppleBar()
    private val page = Robolectric.buildActivity(ComponentActivity::class.java).setup()

    /** Where the named parts begin, from the top, in dp. */
    private val tops = mutableMapOf<String, Int>()

    private fun draw(menu: SideMenu = SideMenu.TabsOnTop, content: @Composable () -> Unit) {
        page.get().setContent {
            GhemotocTheme { CompositionLocalProvider(LocalAppleBar provides bar, LocalSideMenu provides menu, content = content) }
        }
        shadowOf(Looper.getMainLooper()).idle()
    }

    /** A part 40 high that notes where it stands. */
    @Composable
    private fun Part(name: String, modifier: Modifier = Modifier) = Box(
        modifier.size(40.dp).onGloballyPositioned { tops[name] = (it.positionInRoot().y / page.get().resources.displayMetrics.density).toInt() },
    )

    /** A page with a line first and a row under it. */
    @Composable
    private fun PageWithLine(startsWithLine: Boolean) = ListPage(Modifier, bar = { ScreenTopBar("Forest Ghosts") }) {
        PageList(startsWithLine = startsWithLine) {
            item { Box(if (startsWithLine) Modifier.sentenceUnderAppleTitle() else Modifier) { Part("line") } }
            item { Part("row") }
        }
    }

    @AfterTest
    fun closePage() {
        page.closeForGood()
    }

    @Test
    fun `a place hands its buttons to the line of the tabs and draws no row of its own`() {
        draw {
            ListPage(Modifier, bar = { PageTitle("Home") { InboxButton(12) {} } }) { Part("content") }
        }
        assertNull(bar.title)
        assertEquals(listOf("messages" to "9+"), bar.buttons.map { it.icon to it.badge })
        assertEquals(0, tops["content"])
    }

    @Test
    fun `the Inbox and a shelf from the menu leave their name to the tabs and keep their buttons`() {
        draw {
            CompositionLocalProvider(LocalIsMenuPage provides true) {
                ScreenTopBar("Gothic") { IconButton(GhemotocIcons.Share, "Share", {}) }
            }
        }
        assertNull(bar.title)
        assertEquals(listOf("Share"), bar.buttons.map { it.spokenName })
    }

    @Test
    fun `a page on top of a place keeps its title`() {
        draw { ScreenTopBar("Playwrights") }
        assertEquals("Playwrights", bar.title?.text)
    }

    @Test
    fun `the first line moves 21 up into the title's row and the next row follows it`() {
        draw { PageWithLine(startsWithLine = true) }
        assertEquals(-21, tops["line"])
        assertEquals(19, tops["row"])
    }

    @Test
    fun `a page that starts with anything else stays under the title's row`() {
        draw { PageWithLine(startsWithLine = false) }
        assertEquals(0, tops["line"])
        assertEquals(40, tops["row"])
    }

    @Test
    fun `with the menu open and on an iPhone nothing moves`() {
        listOf(SideMenu.Open, SideMenu.None).forEach { menu ->
            draw(menu) { PageWithLine(startsWithLine = true) }
            assertEquals(0, tops["line"], "$menu")
        }
    }
}
