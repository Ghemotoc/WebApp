/*
 * GhemotocTypography: the website's type scale as Compose text styles and Material 3 roles
 * (APPS-2g, ADR 0017).
 *
 * Who calls it: GhemotocTheme passes ghemotocTypography(fonts) to MaterialTheme, so Material
 * components (buttons, the navigation bar, fields) draw the new look's type; screens that need a
 * website style by name use GhemotocTokens.type (GhemotocTypeScale.title.toTextStyle()).
 * What it calls next: GhemotocTypeScale.kt, generated from src/styles/index.css. Only the mapping
 * below is hand-written: which website style plays which Material role.
 *
 * Sizes are sp, so every style grows with the phone's text size setting (Dynamic Type on iPhone,
 * font scale on Android): the accessibility baseline (Morgan, 2025; WCAG 2.2 AA 1.4.4).
 * Fonts: Literata and Inter, bundled in GhemotocFonts.kt (APPS-2h).
 */
package tech.ghemotoc.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.runtime.Composable
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp

/**
 * Turns one generated style into a Compose TextStyle.
 * Capitals (the kicker) are not drawn here: the caller upper-cases the text, as the website's CSS
 * does, so screen readers still read the words as written.
 *
 * @param fonts the families to draw in.
 * @return the TextStyle, with the line height centred on the text as the browser does.
 */
fun GhemotocTextStyle.toTextStyle(fonts: GhemotocFonts): TextStyle = TextStyle(
    fontFamily = fonts.forRole(role),
    fontWeight = FontWeight(weight),
    fontSize = size.sp,
    lineHeight = lineHeight.sp,
    letterSpacing = letterSpacingEm.em,
    lineHeightStyle = LineHeightStyle(
        alignment = LineHeightStyle.Alignment.Center,
        trim = LineHeightStyle.Trim.None,
    ),
    lineBreak = lineBreak,
)

/** The regular text of a page; labels and buttons are heavier. */
private const val REGULAR = 400

/**
 * Where a line ends (S1-E16-47; the website's text-wrap-style, S1-E20-20): a heading gets lines of
 * about the same length, and a paragraph doesn't end on one short word. Labels, buttons and the
 * story's own text stay as they are. Only Android follows this: Compose Multiplatform 1.13.0 ignores it
 * on iPhone, where the non-breaking spaces in the texts do the work.
 */
private val GhemotocTextStyle.lineBreak: LineBreak
    get() = when {
        role == GhemotocFontRole.Heading -> LineBreak.Heading
        role == GhemotocFontRole.Body && weight == REGULAR -> LineBreak.Paragraph
        else -> LineBreak.Unspecified
    }

/** For text that somebody types: its lines must not jump while a word is added. */
internal fun TextStyle.whileTyping(): TextStyle = copy(lineBreak = LineBreak.Simple)

/** The same inside a screen, in the theme's fonts: GhemotocTypeScale.title.toTextStyle(). */
@Composable
fun GhemotocTextStyle.toTextStyle(): TextStyle = toTextStyle(GhemotocTokens.fonts)

/**
 * Says which website style plays each Material 3 type role.
 * - display: the big landing styles (display-2, display) and the page title (title).
 * - headline: page title, section headings (title, h2, heading).
 * - title: sheet, dialog and card titles (subheading, card-title) and labels.
 * - body: long reading text (long), interface text (body) and meta lines (meta).
 * - label: buttons and tabs (label) and small meta (meta). The kicker is never a Material role:
 *   the new look draws no eyebrows (Robert, 14 Dec 2026).
 *
 * @param fonts the families to draw in.
 * @return the Material typography.
 */
fun ghemotocTypography(fonts: GhemotocFonts): Typography = Typography(
    displayLarge = GhemotocTypeScale.display2.toTextStyle(fonts),
    displayMedium = GhemotocTypeScale.display.toTextStyle(fonts),
    displaySmall = GhemotocTypeScale.title.toTextStyle(fonts),
    headlineLarge = GhemotocTypeScale.title.toTextStyle(fonts),
    headlineMedium = GhemotocTypeScale.h2.toTextStyle(fonts),
    headlineSmall = GhemotocTypeScale.heading.toTextStyle(fonts),
    titleLarge = GhemotocTypeScale.subheading.toTextStyle(fonts),
    titleMedium = GhemotocTypeScale.cardTitle.toTextStyle(fonts),
    titleSmall = GhemotocTypeScale.label.toTextStyle(fonts),
    bodyLarge = GhemotocTypeScale.long.toTextStyle(fonts),
    bodyMedium = GhemotocTypeScale.body.toTextStyle(fonts),
    bodySmall = GhemotocTypeScale.meta.toTextStyle(fonts),
    labelLarge = GhemotocTypeScale.label.toTextStyle(fonts),
    labelMedium = GhemotocTypeScale.meta.toTextStyle(fonts),
    labelSmall = GhemotocTypeScale.meta.toTextStyle(fonts),
)
