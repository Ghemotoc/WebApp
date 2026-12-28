/*
 * A story's cover, drawn like the website's DrawnCover (APPS-HUB-1; src/components/covers/
 * DrawnCover.tsx and the cover-* styles in src/styles/index.css, board Q01-Covers), or the
 * writer's own picture (APPS-PIC-1, UploadedCover.kt).
 * Who calls it: Home's Continue reading card and shelves, Library, the story page, and the file of
 * a downloaded classic (BookCover.kt).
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
import androidx.compose.ui.text.TextMeasurer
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
import tech.ghemotoc.core.rules.CoverTitleRoom
import tech.ghemotoc.core.rules.MINIMUM_COVER_TITLE_SIZE
import tech.ghemotoc.core.rules.coverTitleFit
import tech.ghemotoc.core.rules.coverTitleWords
import tech.ghemotoc.core.rules.coverWriterFit
import tech.ghemotoc.core.rules.roomForTitle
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

/** How tall the words on the label may be: the website's 104, and its 13 more for a long title (S1-E3-21). */
private const val LABEL_HEIGHT = 117.0

/** The margin beside a Big title, and the one room it has. */
private const val BIG_TITLE_EDGE = 9.0
private val BIG_TITLE_ROOM = listOf(LabelRoom(width = 100.0, edge = BIG_TITLE_EDGE))

/** Several authors together stop after three lines (index.css .cover-words-by). */
private const val MOST_WRITER_LINES = 3

/** The room between the short line and the name, in name sizes. */
private const val UNDER_LINE = 0.9f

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

/**
 * The drawn cover by day, without corners or a shadow: the picture inside a downloaded classic
 * (S1-E16-32). A picture the writer uploaded isn't used; its automatic cover is drawn instead.
 */
@Composable
internal fun FlatStoryCover(title: String, writer: String, choice: CoverChoice, width: Dp) {
    Box(Modifier.width(width).aspectRatio(2f / 3f).background(choice.background.paint(isNight = false))) {
        DrawnParts(CoverWords(title, writer, choice, width), isNight = false)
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
    val writer = writerLook(words)
    val place = titleLook(words, writer, LABEL_ROOMS) { LABEL_HEIGHT - writer.height }
    Column(
        Modifier
            .align(Alignment.TopCenter)
            .padding(top = words.share(LABEL_TOP))
            .width(words.share(place.room.width))
            .background(CoverPaper, RoundedCornerShape(GhemotocRadii.tail))
            .padding(horizontal = words.share(place.room.edge), vertical = words.share(LABEL_ENDS)),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        CoverTitle(words, place.style, colour = CoverDarkInk, align = TextAlign.Center)
        WriterLine(words, writer, colour = CoverDarkInk, lineColour = CoverRaspberry)
    }
}

/** The Big title look, and the words over an Initial's big letter. */
@Composable
private fun BigTitle(words: CoverWords) {
    val writer = writerLook(words)
    val place = titleLook(words, writer, BIG_TITLE_ROOM) { it.heightOver(writer.height) }
    val colour = words.choice.background.words
    Column(
        Modifier
            .fillMaxSize()
            .padding(start = words.share(BIG_TITLE_EDGE), end = words.share(BIG_TITLE_EDGE), top = words.share(13.5)),
    ) {
        CoverTitle(words, place.style, colour = colour, align = TextAlign.Start)
        WriterLine(words, writer, colour = colour, lineColour = colour)
    }
}

/** How a title is drawn: its style, with the size at which it fits, and the room that holds it. */
private class TitleLook(val style: TextStyle, val room: LabelRoom)

/**
 * Finds the size and the room of the title. The estimate of CoverTitle.kt gives the first size, as
 * on the website; then the words are measured as this phone draws them, so none ever breaks.
 *
 * @param rooms the rooms to try, the preferred one first.
 * @param roomHeight how tall the title may be, as a percentage of the cover's width.
 */
@Composable
private fun titleLook(
    words: CoverWords,
    writer: WriterLook,
    rooms: List<LabelRoom>,
    roomHeight: (CoverTitleRoom) -> Double,
): TitleLook {
    val choice = words.choice
    val room = roomForTitle(choice.look)
    val fit = coverTitleFit(words.title, choice.look, choice.font, writer.height)
    val size = words.titleSize(room.baseSize * fit)
    val style = coverTextStyle(choice.font, size, room.lineHeight.toFloat())
    val measurer = rememberTextMeasurer()
    val pixels = with(LocalDensity.current) { words.width.toPx() }
    val place = remember(words.title, style, pixels, writer.height) {
        titlePlaceFor(rooms) { step, wanted ->
            // A pixel to spare, because the layout rounds the room to whole pixels.
            val lineWidth = (pixels * wanted.words / 100).toInt() - 1
            measurer.fits(words.title, style.scaled(step), lineWidth, pixels * roomHeight(room) / 100)
        }
    }
    return TitleLook(style.scaled(place.step), place.room)
}

/** Whether every word of [title] fits a line and every line fits the height, both in pixels. */
private fun TextMeasurer.fits(title: String, style: TextStyle, lineWidth: Int, height: Double): Boolean {
    if (coverTitleWords(title).any { measure(it, style, softWrap = false).size.width > lineWidth }) return false
    return measure(title, style, constraints = Constraints(maxWidth = lineWidth)).size.height <= height
}

/** The same style, [step] times as large. */
private fun TextStyle.scaled(step: Double): TextStyle = copy(fontSize = fontSize * step, lineHeight = lineHeight * step)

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
 * The size a title starts from: its share of the width, 11 at least. A narrow cover always takes 11,
 * so neighbours on a shelf have titles of one size; only a title no label holds gets smaller.
 */
private fun CoverWords.titleSize(percent: Double): Dp {
    val smallest = MINIMUM_COVER_TITLE_SIZE.dp
    return if (width >= FULL_WORDS_WIDTH) max(smallest, share(percent)) else smallest
}

/** The whole title, wrapped on spaces. */
@Composable
private fun CoverTitle(words: CoverWords, style: TextStyle, colour: Color, align: TextAlign) {
    Text(text = words.title, modifier = Modifier.fillMaxWidth(), color = colour, style = style.copy(textAlign = align))
}

/**
 * How the writer's line is drawn.
 *
 * @property size the name's size, or null when the cover has no writer's line.
 * @property maxLines one for a name of one word, which is cut rather than broken; three for several
 *   authors together (S1-E3-21).
 * @property height how tall the line is with what stands above it, as a percentage of the cover's width.
 */
private class WriterLook(val size: Dp?, val style: TextStyle, val maxLines: Int, val height: Double)

/** Works out the writer's line, so that the title leaves it its room. */
@Composable
private fun writerLook(words: CoverWords): WriterLook {
    val look = words.choice.look
    val baseSize = if (look == CoverTitleLook.LABEL) 6.0 else 6.5
    val size = max(SMALLEST_WRITER, words.share(baseSize * coverWriterFit(words.writer, look)))
    val style = coverTextStyle(CoverTitleFont.SANS, size, lineHeight = 1.3f).copy(
        fontWeight = FontWeight.Normal,
        textAlign = if (look == CoverTitleLook.LABEL) TextAlign.Center else TextAlign.Start,
    )
    val maxLines = if (words.writer.none { it.isWhitespace() }) 1 else MOST_WRITER_LINES
    if (words.width < FULL_WORDS_WIDTH || words.writer.isBlank()) return WriterLook(null, style, maxLines, height = 0.0)
    val measurer = rememberTextMeasurer()
    val density = LocalDensity.current
    val height = remember(words.writer, style, words.width, density) {
        val pixels = with(density) { words.width.toPx() }
        // The narrowest room a label gives the name, where it takes the most lines.
        val line = Constraints(maxWidth = (pixels * roomForTitle(look).width / 100).toInt())
        val name = measurer.measure(words.writer, style, TextOverflow.Ellipsis, maxLines = maxLines, constraints = line)
        val above = with(density) { (size * (1 + UNDER_LINE) + GhemotocFixed.coverLine).toPx() }
        (name.size.height + above) * 100.0 / pixels
    }
    return WriterLook(size, style, maxLines, height)
}

/** The short line and the writer's name under the title, from 100 dp. */
@Composable
private fun WriterLine(words: CoverWords, writer: WriterLook, colour: Color, lineColour: Color) {
    val size = writer.size ?: return
    // Step 1: the short line, a fifth of the room, above the name.
    Spacer(Modifier.height(size))
    Box(Modifier.fillMaxWidth(0.2f).height(GhemotocFixed.coverLine).background(lineColour))
    Spacer(Modifier.height(size * UNDER_LINE))
    // Step 2: the name.
    Text(
        text = words.writer,
        modifier = Modifier.fillMaxWidth(),
        color = colour,
        maxLines = writer.maxLines,
        overflow = TextOverflow.Ellipsis,
        style = writer.style,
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
