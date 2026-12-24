/*
 * A story's cover, drawn like the website's DrawnCover (APPS-HUB-1; src/components/covers/
 * DrawnCover.tsx and the cover-* styles in src/styles/index.css, board Q01-Covers), or the
 * writer's own picture (APPS-PIC-1, UploadedCover.kt).
 * Who calls it: Home's Continue reading card and shelves, Library, and later the story page.
 * What it calls next: CoverDesigns.kt and CoverArtwork.kt for colours and patterns, and
 * CoverTitle.kt in :shared:core for the size at which the whole title fits.
 *
 * Every size inside a cover is a share of its width, so a cover looks the same at any size and
 * its words don't grow with the phone's text size. Screens therefore also give the title and the
 * writer as text, beside the cover or as its spoken name.
 */
package tech.ghemotoc.ui.covers

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.max
import tech.ghemotoc.core.rules.CoverTitleFont
import tech.ghemotoc.core.rules.CoverTitleLook
import tech.ghemotoc.core.rules.MINIMUM_COVER_TITLE_SIZE
import tech.ghemotoc.core.rules.coverTitleFit
import tech.ghemotoc.core.rules.coverWriterFit
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LocalGhemotocColors

/** From this width the title grows with the cover and the writer's name stands under it. */
private val FULL_WORDS_WIDTH = GhemotocFixed.coverFullWordsFrom

/** Under this width a cover draws no words (design books, item 19). */
private val NO_WORDS_WIDTH = GhemotocFixed.coverWordsFrom

/** Where the paper label starts, and the room above and under its words, as shares of the width. */
private const val LABEL_TOP = 18.0
private const val LABEL_ENDS = 5.0

/** The height of a line of the title on the label. */
private const val LABEL_LINE = 1.25f

/** A cover is half as tall again as it is wide. */
private const val COVER_HEIGHT = 150.0

/** The smallest size of the writer's name (index.css .cover-words-by). */
private val SMALLEST_WRITER = GhemotocFixed.coverSmallestWriter

/** What the words need to know: the cover's width and the choice. */
private class CoverWords(val title: String, val writer: String, val choice: CoverChoice, val width: Dp) {
    /** [percent] of the cover's width (the website's cqi unit). */
    fun share(percent: Double): Dp = width * (percent / 100).toFloat()
}

/**
 * Draws a cover, 2:3, with 6 dp corners and the cover shadow by day.
 *
 * @param title the story's title; always drawn whole.
 * @param writer the writer as [coverWriterName] gives it.
 * @param choice the design, from [coverFor] or [coversForRow].
 * @param width the cover's width; the canvas uses 112 dp on cards and shelves.
 * @param spokenName what a screen reader says for the cover, or null when the title is written
 *   beside it, so nothing is read twice.
 */
@Composable
fun StoryCover(
    title: String,
    writer: String,
    choice: CoverChoice,
    width: Dp,
    modifier: Modifier = Modifier,
    spokenName: String? = null,
) {
    val isNight = LocalGhemotocColors.current === GhemotocNightColors
    val shape = RoundedCornerShape(GhemotocRadii.cover)
    val words = CoverWords(title, writer, choice, width)
    Box(
        modifier
            // One spoken name, or none: the words drawn inside are never read on their own.
            .clearAndSetSemantics { if (spokenName != null) contentDescription = spokenName }
            .width(width)
            .aspectRatio(2f / 3f)
            // The website's cover shadow, by day only (--shadow-cover).
            .shadow(if (isNight) GhemotocSpace.none else GhemotocFixed.coverShadow, shape)
            .clip(shape)
            .background(choice.background.paint(isNight)),
    ) {
        val upload = choice.upload
        if (upload == null) {
            DrawnParts(words, isNight)
        } else {
            UploadedCover(
                upload,
                hasRoomForWords = width >= NO_WORDS_WIDTH,
                // The website's label over a picture is always in Literata.
                label = { PaperLabel(CoverWords(title, writer, choice.copy(font = CoverTitleFont.READING), width)) },
                automatic = { DrawnParts(words, isNight) },
            )
        }
    }
}

/** What stands on the cover's colour: the pattern or the big letter, and the words. */
@Composable
private fun BoxScope.DrawnParts(words: CoverWords, isNight: Boolean) {
    val choice = words.choice
    val hasWords = words.width >= NO_WORDS_WIDTH
    when (choice.look) {
        CoverTitleLook.LABEL -> {
            if (choice.pattern != null) PatternArtwork(choice.pattern, choice.accent.paint(isNight))
            if (hasWords) PaperLabel(words)
        }
        CoverTitleLook.BIG_TITLE -> if (hasWords) BigTitle(words)
        CoverTitleLook.INITIAL -> {
            BigInitial(words)
            if (hasWords) BigTitle(words)
        }
    }
}

/** The pattern, scaled to fill the cover from its foot up (the website's xMidYMax slice). */
@Composable
private fun PatternArtwork(pattern: CoverPattern, accent: Color) {
    // The paths are parsed once per pattern, not on every frame.
    val artwork = remember(pattern) { artworkFor(pattern) }
    val fill = remember(pattern) { pathOf(artwork.fillPath) }
    val stroke = remember(pattern) { pathOf(artwork.strokePath) }
    Box(Modifier.fillMaxSize().drawBehind { drawArtwork(fill, stroke, artwork.strokeWidth, accent) })
}

/** Reads an SVG path; an empty text is an empty path. */
private fun pathOf(svgPath: String): Path =
    if (svgPath.isEmpty()) Path() else PathParser().parsePathString(svgPath).toPath()

/** Draws both paths on the 100 x 160 canvas, scaled to cover the box and cut at its top. */
private fun DrawScope.drawArtwork(fill: Path, stroke: Path, strokeWidth: Float, accent: Color) {
    val scale = maxOf(size.width / ARTWORK_WIDTH, size.height / ARTWORK_HEIGHT)
    val left = (size.width - ARTWORK_WIDTH * scale) / 2
    val top = size.height - ARTWORK_HEIGHT * scale
    withTransform({
        translate(left, top)
        scale(scale, scale, pivot = Offset.Zero)
    }) {
        drawPath(fill, accent)
        drawPath(stroke, accent, style = Stroke(strokeWidth, cap = StrokeCap.Round, join = StrokeJoin.Round))
    }
}

/** The Label look: a paper label 12% from the top, holding the title and the writer. */
@Composable
private fun BoxScope.PaperLabel(words: CoverWords) {
    val fit = coverTitleFit(words.title, words.choice.look, words.choice.font)
    val titleSize = words.titleSize(12.0 * fit)
    val title = measuredTitle(words, coverTextStyle(words.choice.font, titleSize, LABEL_LINE))
    val room = labelRoomFor(title.longestWord) { room ->
        title.height(room.words) <= COVER_HEIGHT - LABEL_TOP - 2 * LABEL_ENDS
    }
    // A very long title at the smallest size starts higher, so its last line stays on the cover.
    val top = (COVER_HEIGHT - 2 * LABEL_ENDS - title.height(room.words)).coerceIn(0.0, LABEL_TOP)
    Column(
        Modifier
            .align(Alignment.TopCenter)
            .padding(top = words.share(top))
            .width(words.share(room.width))
            .background(CoverPaper, RoundedCornerShape(GhemotocRadii.tail))
            .padding(horizontal = words.share(room.edge), vertical = words.share(LABEL_ENDS)),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        CoverTitle(words, titleSize, lineHeight = LABEL_LINE, colour = CoverDarkInk, align = TextAlign.Center)
        WriterLine(words, baseSize = 6.0, colour = CoverDarkInk, lineColour = CoverRaspberry)
    }
}

/**
 * The title as the font draws it, in shares of the cover's width.
 *
 * @property longestWord how wide the widest word is.
 * @property height how tall the title is when its lines are as wide as the number given.
 */
private class MeasuredTitle(val longestWord: Double, val height: (Double) -> Double)

/** Measures the title in [style]; the estimate in CoverTitle.kt is too rough for a narrow cover. */
@Composable
private fun measuredTitle(words: CoverWords, style: TextStyle): MeasuredTitle {
    val measurer = rememberTextMeasurer()
    val pixels = with(LocalDensity.current) { words.width.toPx() }
    return remember(words.title, style, pixels) {
        val longest = words.title.split(' ').maxOf { measurer.measure(it, style, softWrap = false).size.width }
        MeasuredTitle(longest * 100.0 / pixels) { lineWidth ->
            val line = Constraints(maxWidth = (pixels * lineWidth / 100).toInt())
            measurer.measure(words.title, style, constraints = line).size.height * 100.0 / pixels
        }
    }
}

/** The Big title look, and the words over an Initial's big letter. */
@Composable
private fun BigTitle(words: CoverWords) {
    val fit = coverTitleFit(words.title, words.choice.look, words.choice.font)
    val colour = words.choice.background.words
    Column(
        Modifier
            .fillMaxSize()
            .padding(start = words.share(9.0), end = words.share(9.0), top = words.share(13.5)),
    ) {
        CoverTitle(words, words.titleSize(17.0 * fit), lineHeight = 1.04f, colour = colour, align = TextAlign.Start)
        WriterLine(words, baseSize = 6.5, colour = colour, lineColour = colour)
    }
}

/** The Initial look's first letter, huge and faint, cut by the cover's edge and foot. */
@Composable
private fun BoxScope.BigInitial(words: CoverWords) {
    val background = words.choice.background
    val strength = if (background.hasWhiteWords) 0.32f else 0.14f
    Text(
        text = firstLetter(words.title),
        modifier = Modifier
            .align(Alignment.BottomEnd)
            .offset(x = words.share(8.0), y = words.share(16.0 * 1.5)),
        color = background.words.copy(alpha = strength),
        maxLines = 1,
        softWrap = false,
        overflow = TextOverflow.Visible,
        style = coverTextStyle(words.choice.font, words.share(112.0), lineHeight = 1f),
    )
}

/** The first letter of [title], keeping one outside the basic plane whole. */
internal fun firstLetter(title: String): String {
    val trimmed = title.trim()
    if (trimmed.isEmpty()) return ""
    val isPair = trimmed.first().isHighSurrogate() && trimmed.length > 1
    return trimmed.take(if (isPair) 2 else 1)
}

/**
 * The title's size: its share of the width, never under 11. A narrow cover always takes 11, so
 * neighbours on a shelf have titles of one size.
 */
private fun CoverWords.titleSize(percent: Double): Dp {
    val smallest = MINIMUM_COVER_TITLE_SIZE.dp
    return if (width >= FULL_WORDS_WIDTH) max(smallest, share(percent)) else smallest
}

/** The whole title, wrapped on spaces. */
@Composable
private fun CoverTitle(words: CoverWords, size: Dp, lineHeight: Float, colour: Color, align: TextAlign) {
    Text(
        text = words.title,
        modifier = Modifier.fillMaxWidth(),
        color = colour,
        style = coverTextStyle(words.choice.font, size, lineHeight).copy(textAlign = align),
    )
}

/** The short line and the writer's name under the title, from 100 dp. */
@Composable
private fun WriterLine(words: CoverWords, baseSize: Double, colour: Color, lineColour: Color) {
    if (words.width < FULL_WORDS_WIDTH || words.writer.isBlank()) return
    val look = words.choice.look
    val size = max(SMALLEST_WRITER, words.share(baseSize * coverWriterFit(words.writer, look)))
    val isOneWord = words.writer.none { it.isWhitespace() }
    // Step 1: the short line, a fifth of the room, above the name.
    Spacer(Modifier.height(size))
    Box(Modifier.fillMaxWidth(0.2f).height(GhemotocFixed.coverLine).background(lineColour))
    Spacer(Modifier.height(size * 0.9f))
    // Step 2: the name. One word stays on one line; a pen name may take two.
    Text(
        text = words.writer,
        modifier = Modifier.fillMaxWidth(),
        color = colour,
        maxLines = if (isOneWord) 1 else 2,
        overflow = TextOverflow.Ellipsis,
        style = coverTextStyle(CoverTitleFont.SANS, size, lineHeight = 1.3f).copy(
            fontWeight = FontWeight.Normal,
            textAlign = if (look == CoverTitleLook.LABEL) TextAlign.Center else TextAlign.Start,
        ),
    )
}

/** Text at a size in dp, so the words on a cover stay in proportion whatever the text size setting. */
@Composable
private fun coverTextStyle(font: CoverTitleFont, size: Dp, lineHeight: Float): TextStyle {
    val density = LocalDensity.current
    val family = coverFontFamily(font)
    return with(density) {
        TextStyle(
            fontFamily = family,
            fontWeight = if (font == CoverTitleFont.HAND) FontWeight.Normal else FontWeight.SemiBold,
            fontSize = size.toSp(),
            lineHeight = (size * lineHeight).toSp(),
        )
    }
}

/** The family of a title font, from the fonts the app bundles (APPS-2h). */
@Composable
private fun coverFontFamily(font: CoverTitleFont): FontFamily {
    val fonts = GhemotocTokens.fonts
    return when (font) {
        CoverTitleFont.READING -> fonts.story
        CoverTitleFont.DISPLAY -> fonts.display
        CoverTitleFont.SANS -> fonts.body
        CoverTitleFont.HAND -> fonts.handwriting
    }
}
