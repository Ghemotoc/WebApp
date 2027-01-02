/*
 * The big words of the empty pages fit in ten languages, at one size for every page (S1-E16-80).
 * Who calls it: the test run. What it calls next: BigHeadline, drawn with the app's own letters.
 */
package tech.ghemotoc.android.components

import android.app.Application
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Recomposer
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.dp
import java.io.File
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.Dispatchers
import org.jetbrains.compose.resources.stringResource
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import tech.ghemotoc.ui.components.BigHeadline
import tech.ghemotoc.ui.components.bigHeadlines
import tech.ghemotoc.ui.theme.GhemotocTheme

private val LANGUAGES = listOf("en", "ro", "sv", "nb", "da", "de", "fr", "es", "it", "pt")

/** Each phone's width and the margin that the design gives it. */
private val PHONES = mapOf(360 to 20, 375 to 20, 402 to 32, 430 to 32)

@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], application = Application::class)
class BigHeadlineTest {
    /** Draws every headline under each other. @return where the lines of each ended up. */
    private fun draw(language: String, width: Int, margin: Int, textSize: Float = 1f, height: Int = 800): List<TextLayoutResult> {
        RuntimeEnvironment.setQualifiers("$language-w${width}dp-h${height}dp-xhdpi")
        RuntimeEnvironment.setFontScale(textSize)
        val drawn = mutableMapOf<Int, TextLayoutResult>()
        val page = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        // An engine of its own: Android's is one for the whole run, and a page closed in the middle of a
        // drawing would leave it waiting, so that no later test's page ever came to life.
        val engine = Recomposer(Dispatchers.Main.immediate)
        page.get().setContent(engine) {
            GhemotocTheme {
                Column(Modifier.verticalScroll(rememberScrollState()).padding(horizontal = margin.dp)) {
                    bigHeadlines.forEachIndexed { place, words -> BigHeadline(stringResource(words)) { drawn[place] = it } }
                }
            }
        }
        shadowOf(Looper.getMainLooper()).idle()
        engine.cancel()
        page.closeForGood()
        return drawn.toSortedMap().values.toList()
    }

    /** The size in dp, whatever text size the phone is set to. */
    private val TextLayoutResult.dpSize: Float get() = layoutInput.style.fontSize.value * layoutInput.density.fontScale

    private val TextLayoutResult.words: String get() = layoutInput.text.text

    private fun checkLines(name: String, headlines: List<TextLayoutResult>) {
        assertEquals(bigHeadlines.size, headlines.size, name)
        headlines.forEach {
            assertEquals(it.words.lines().size, it.lineCount, "$name breaks a line of: ${it.words}")
            assertTrue(!it.hasVisualOverflow, "$name cuts: ${it.words}")
        }
        assertEquals(1, headlines.map { it.dpSize }.distinct().size, "$name has more than one size")
    }

    @Test
    fun `in ten languages every line fits on every phone and every page has one size`() {
        for (language in LANGUAGES) {
            for ((width, margin) in PHONES) {
                val name = "$language on $width"
                val headlines = draw(language, width, margin)
                checkLines(name, headlines)
                println("$name: ${headlines.first().dpSize}")
            }
        }
    }

    @Test
    fun `in ten languages every line fits on a tablet, also upright`() {
        for (language in LANGUAGES) {
            for (width in listOf(744, 820, 1032)) {
                val headlines = draw(language, width, margin = 64, height = 1100)
                checkLines("$language on $width", headlines)
                println("$language on $width: ${headlines.first().dpSize}")
            }
        }
    }

    @Test
    fun `large text in the settings leaves the headline as it is`() {
        val usual = draw("en", 402, margin = 32).first().dpSize
        assertEquals(usual, draw("en", 402, margin = 32, textSize = 2f).first().dpSize, absoluteTolerance = 0.1f)
    }

    @Test
    fun `in a very narrow window a long line breaks and the words stay 32`() {
        val headlines = draw("de", 280, margin = 20)
        assertEquals(32f, headlines.first().dpSize, absoluteTolerance = 0.1f)
        assertTrue(headlines.any { it.lineCount > it.words.lines().size })
        assertTrue(headlines.none { it.hasVisualOverflow })
    }

    @Test
    fun `every headline of the empty pages is in the list that finds the size`() {
        val texts = File("../shared/ui/src/commonMain/composeResources/values/text_appEmptyPages.xml").readText()
        val written = Regex("""name="(appEmptyPages__headline__\w+)"""").findAll(texts).map { it.groupValues[1] }.toSet()
        assertEquals(written, bigHeadlines.map { it.key }.filter { it.startsWith("appEmptyPages") }.toSet())
    }
}
