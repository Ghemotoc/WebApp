/*
 * The texts the team changes on the website show in the app, and a wrong one never does (S1-E16-115).
 * Who calls it: the test run. What it calls next: FollowTeamTexts and the app's own text functions,
 * with the real texts of the app.
 */
package tech.ghemotoc.android.teamtexts

import android.app.Application
import android.icu.text.PluralRules
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Recomposer
import java.util.Locale
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.android.components.closeForGood
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.android.pictures.FixedSession
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__handle__free
import tech.ghemotoc.ui.resources.common__nav__home
import tech.ghemotoc.ui.resources.library__lists__count
import tech.ghemotoc.ui.teamtexts.ChangedTexts
import tech.ghemotoc.ui.teamtexts.FollowTeamTexts
import tech.ghemotoc.ui.teamtexts.TeamWords
import tech.ghemotoc.ui.teamtexts.appTextsFrom
import tech.ghemotoc.ui.teamtexts.getString
import tech.ghemotoc.ui.teamtexts.ownTexts
import tech.ghemotoc.ui.teamtexts.pluralForm
import tech.ghemotoc.ui.teamtexts.pluralStringResource
import tech.ghemotoc.ui.teamtexts.readTeamTexts
import tech.ghemotoc.ui.teamtexts.stringResource

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = Application::class, qualifiers = "en")
class TeamTextsOnScreenTest {
    private val database = FakeHomeDatabase()
    private val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = false), database)

    /** What the team changed, as the database sends it. */
    private fun teamChanged(vararg texts: Pair<String, String>) {
        database.answers["published_interface_text"] =
            texts.joinToString(",", "[", "]") { (key, text) -> """{"text_key":"$key","text":"$text"}""" }
    }

    /**
     * Opens the app, and leaves it open until the changed texts came when [areTextsComing].
     *
     * @return the words of the first drawing.
     */
    private fun openApp(areTextsComing: Boolean = false): List<String> {
        lateinit var drawn: List<String>
        val page = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        // An engine of its own, as in BigHeadlineTest: it draws once and leaves nothing for later pages.
        val engine = Recomposer(Dispatchers.Main.immediate)
        page.get().setContent(engine) {
            CompositionLocalProvider(LocalGhemotocBackend provides backend) {
                FollowTeamTexts()
                drawn = listOf(
                    stringResource(Res.string.common__nav__home),
                    stringResource(Res.string.account__handle__free, "@ana"),
                    pluralStringResource(Res.plurals.library__lists__count, 1, "1"),
                    pluralStringResource(Res.plurals.library__lists__count, 3, "3"),
                )
            }
        }
        shadowOf(Looper.getMainLooper()).idle()
        // The texts are sorted away from the screen's thread, so the page gets real time for it: 10 seconds at most.
        var turns = 0
        while (areTextsComing && turns < 500 && TeamWords.shown.text("common__nav__home") == null) {
            Thread.sleep(20)
            shadowOf(Looper.getMainLooper()).idle()
            turns += 1
        }
        engine.cancel()
        page.closeForGood()
        return drawn
    }

    /** As after the app was closed: only what the phone keeps is left. */
    private fun closeApp() {
        TeamWords.shown = ChangedTexts()
    }

    @AfterTest
    fun tidyUp() = closeApp()

    @Test
    fun `a changed text shows, and at the next start it is there from the first drawing`() {
        teamChanged(
            "common:nav.home" to "Front page",
            "account:handle.free" to "{{handle}} can be yours",
            "library:lists.count_one" to "A single story",
            "library:lists.count_other" to "{{count, number}} stories in it",
        )
        val changed = listOf("Front page", "@ana can be yours", "A single story", "3 stories in it")
        assertEquals("Home", openApp(areTextsComing = true).first())
        assertEquals(changed, openApp())
        closeApp()
        database.problems["published_interface_text"] = DataProblem.Offline
        assertEquals(changed, openApp())
        assertEquals("Front page", runBlocking { getString(Res.string.common__nav__home) })
    }

    @Test
    fun `without a connection the built-in text shows`() {
        database.problems["published_interface_text"] = DataProblem.Offline
        assertEquals("Home", openApp().first())
        assertEquals(listOf("published_interface_text"), database.asked)
        assertEquals("Home", openApp().first())
    }

    @Test
    fun `a text the team puts back is the built-in one again`() {
        teamChanged()
        TeamWords.shown = ChangedTexts("en", mapOf("common__nav__home" to "Front page"))
        assertEquals("Front page", runBlocking { getString(Res.string.common__nav__home) })
        runBlocking { readTeamTexts(backend.teamTexts, "en") }
        assertEquals("Home", runBlocking { getString(Res.string.common__nav__home) })
    }

    @Test
    fun `a text of a page the app lacks, an unknown one and one with other blanks are left out`() {
        val rows = mapOf(
            "email:footer.help" to "Only in an email",
            "common:nav.noSuchText" to "Nothing",
            "nofile" to "Nothing",
            "account:handle.free" to "Yours, {{name}}",
            "account:handle.outcomes.too_soon" to "Wait a little",
            "common:nav.home" to "Costs %1\$s",
            "common:nav.help" to "  ",
            "library:lists.count_other" to "{{count}} of {{total}}",
            "common:nav.write" to "Write **now** <b>here</b>",
        )
        val kept = runBlocking { appTextsFrom(rows, ownTexts()) }
        assertEquals(mapOf("common__nav__write" to "Write **now** <b>here</b>"), kept)
    }

    @Test
    fun `a text shows its value even when the value looks like a blank`() {
        val texts = ChangedTexts("en", mapOf("a" to "%1\$s and %2\$s"))
        assertEquals("%2\$s and {{b}}", texts.text("a", "%2\$s", "{{b}}"))
        assertEquals(null, texts.text("a", "one"))
        assertEquals("%1\$s and %2\$s", texts.text("a"))
    }

    @Test
    fun `plurals follow the rules of each language`() {
        for (language in listOf("en", "ro", "sv", "nb", "da", "de", "fr", "es", "it", "pt")) {
            val rules = PluralRules.forLocale(Locale.forLanguageTag(language))
            for (count in (0..240) + listOf(1_000, 1_000_000, 2_000_000, 1_000_001)) {
                assertEquals(rules.select(count.toDouble()), pluralForm(language, count), "$count in $language")
            }
        }
    }
}
