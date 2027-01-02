/*
 * The big words of an empty page and of the Log in tab, with the last line raspberry and italic
 * (S1-E16-80; Robert, 1 Jan 2027: "big words is my favorite", "I like it with the italic").
 * Who calls it: the empty pages, which give it their margins.
 * What it calls next: the headlines in appEmptyPages.json and appSignIn.json, to find the one size
 * that fits all of them in the reader's language, so the words never change size between two tabs.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.em
import kotlin.math.floor
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appEmptyPages__headline__classStories
import tech.ghemotoc.ui.resources.appEmptyPages__headline__following
import tech.ghemotoc.ui.resources.appEmptyPages__headline__forum
import tech.ghemotoc.ui.resources.appEmptyPages__headline__library
import tech.ghemotoc.ui.resources.appEmptyPages__headline__libraryVisitor
import tech.ghemotoc.ui.resources.appEmptyPages__headline__messages
import tech.ghemotoc.ui.resources.appEmptyPages__headline__notifications
import tech.ghemotoc.ui.resources.appEmptyPages__headline__shelf
import tech.ghemotoc.ui.resources.appEmptyPages__headline__write
import tech.ghemotoc.ui.resources.appEmptyPages__headline__writeVisitor
import tech.ghemotoc.ui.resources.appSignIn__welcome__readMore
import tech.ghemotoc.ui.resources.appSignIn__welcome__talk
import tech.ghemotoc.ui.resources.appSignIn__welcome__writeMore
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Every headline that shares one size. A new empty page with big words adds its own here. */
val bigHeadlines: List<StringResource> = listOf(
    Res.string.appSignIn__welcome__readMore,
    Res.string.appSignIn__welcome__writeMore,
    Res.string.appSignIn__welcome__talk,
    Res.string.appEmptyPages__headline__forum,
    Res.string.appEmptyPages__headline__library,
    Res.string.appEmptyPages__headline__shelf,
    Res.string.appEmptyPages__headline__libraryVisitor,
    Res.string.appEmptyPages__headline__write,
    Res.string.appEmptyPages__headline__writeVisitor,
    Res.string.appEmptyPages__headline__messages,
    Res.string.appEmptyPages__headline__notifications,
    Res.string.appEmptyPages__headline__following,
    Res.string.appEmptyPages__headline__classStories,
)

/** The upright letters stand a little closer, as in every large heading of ghemotoc. */
private val UPRIGHT_SPACING = (-0.015).em

/** The italic letters stand wider, and f and i stay two letters, so none of them touch. */
private val ITALIC_SPACING = 0.03.em
private const val NO_JOINED_LETTERS = "'liga' off, 'clig' off"

/**
 * The headline. It fills the width it gets and finds its own size in it. Large text in the phone's
 * settings doesn't make it larger: it is the largest thing on the page already.
 *
 * @param text the words, a line break between two lines. The last line is raspberry and italic.
 * @param modifier the page's margins.
 * @param onTextLayout where the lines ended up, for a test.
 */
@Composable
fun BigHeadline(text: String, modifier: Modifier = Modifier, onTextLayout: (TextLayoutResult) -> Unit = {}) {
    val largest = GhemotocText.headlineBig
    val measurer = rememberTextMeasurer()
    val density = LocalDensity.current
    val all = bigHeadlines.map { stringResource(it) }
    BoxWithConstraints(modifier.fillMaxWidth()) {
        val room = constraints.maxWidth
        val style = remember(all, room, largest, density) { largest.fitting(all, room, measurer, density) }
        Text(
            withLastLineItalic(text, GhemotocTokens.colors.link),
            Modifier.semantics { heading() },
            style = style,
            color = GhemotocTokens.colors.heading,
            onTextLayout = onTextLayout,
        )
    }
}

/** The same style at the largest size, in whole dp, at which the widest line of [headlines] fits in [room] pixels. */
private fun TextStyle.fitting(headlines: List<String>, room: Int, measurer: TextMeasurer, density: Density): TextStyle {
    // Step 1: the style without the phone's text size, so a number in it is a number of dp.
    val full = copy(letterSpacing = UPRIGHT_SPACING, lineBreak = LineBreak.Simple)
    val fullSize = full.fontSize.value
    val ownScale = Density(density.density, fontScale = 1f)
    fun widestAt(size: Float): Int = headlines.maxOf { headline ->
        val words = withLastLineItalic(headline, Color.Unspecified)
        measurer.measure(words, full.times(size / fullSize), softWrap = false, density = ownScale).size.width
    }
    // Step 2: a line gets narrower about as evenly as its letters do, so one measurement says the size.
    val smallest = GhemotocFixed.headlineSmallest.value
    var size = floor(fullSize * room / widestAt(fullSize).coerceAtLeast(1)).coerceIn(smallest, fullSize)
    // Step 3: whole pixels can make a line a little wider than that. Under the smallest size it breaks instead.
    while (size > smallest && widestAt(size) > room) size -= 1f
    // Step 4: back to the phone's own measure, which multiplies with the text size again.
    return full.times(size / fullSize / density.fontScale)
}

/** The same style with letters and lines [factor] times as high. */
private fun TextStyle.times(factor: Float): TextStyle = copy(fontSize = fontSize * factor, lineHeight = lineHeight * factor)

/** [text] with its last line in [color], in the real italic letters of the headline's font. */
private fun withLastLineItalic(text: String, color: Color): AnnotatedString = buildAnnotatedString {
    val before = text.substringBeforeLast('\n', missingDelimiterValue = "")
    if (before.isNotEmpty()) append(before + "\n")
    val italic = SpanStyle(color, fontStyle = FontStyle.Italic, letterSpacing = ITALIC_SPACING, fontFeatureSettings = NO_JOINED_LETTERS)
    withStyle(italic) { append(text.substringAfterLast('\n')) }
}
