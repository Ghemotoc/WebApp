/*
 * GhemotocTypography: the website's type scale as Compose text styles and Material 3 roles
 * (APPS-2g, ADR 0017).
 *
 * Who calls it: GhemotocTheme passes ghemotocTypography() to MaterialTheme, so Material
 * components (buttons, the navigation bar, fields) draw the new look's type; screens that need a
 * website style by name use GhemotocTokens.type (GhemotocTypeScale.title.toTextStyle()).
 * What it calls next: GhemotocTypeScale.kt, generated from src/styles/index.css. Only the mapping
 * below is hand-written: which website style plays which Material role.
 *
 * Sizes are sp, so every style grows with the phone's text size setting (Dynamic Type on iPhone,
 * font scale on Android): the accessibility baseline (Morgan, 2025; WCAG 2.2 AA 1.4.4).
 * Fonts: the website draws Literata (headings, story text) and Inter (interface text). Until the
 * font files are bundled in composeResources, headings and story text use the system serif and
 * interface text the system sans, so the hierarchy reads the same; only GhemotocFontFamilies
 * changes when the files arrive.
 */
package tech.ghemotoc.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp

/** The font family each role draws in (system fonts until Literata and Inter are bundled). */
object GhemotocFontFamilies {
    /** Literata on the website: headings. */
    val heading: FontFamily = FontFamily.Serif

    /** Inter on the website: every interface text. */
    val body: FontFamily = FontFamily.SansSerif

    /** Literata on the website: story text in the reader and editor. */
    val story: FontFamily = FontFamily.Serif

    /** The family for a role. */
    fun forRole(role: GhemotocFontRole): FontFamily = when (role) {
        GhemotocFontRole.Heading -> heading
        GhemotocFontRole.Body -> body
        GhemotocFontRole.Story -> story
    }
}

/**
 * Turns one generated style into a Compose TextStyle.
 * Capitals (the kicker) are not drawn here: the caller upper-cases the text, as the website's CSS
 * does, so screen readers still read the words as written.
 *
 * @return the TextStyle, with the line height centred on the text as the browser does.
 */
fun GhemotocTextStyle.toTextStyle(): TextStyle = TextStyle(
    fontFamily = GhemotocFontFamilies.forRole(role),
    fontWeight = FontWeight(weight),
    fontSize = size.sp,
    lineHeight = lineHeight.sp,
    letterSpacing = letterSpacingEm.em,
    lineHeightStyle = LineHeightStyle(
        alignment = LineHeightStyle.Alignment.Center,
        trim = LineHeightStyle.Trim.None,
    ),
)

/**
 * Says which website style plays each Material 3 type role.
 * - display: the big landing styles (display-2, display) and the page title (title).
 * - headline: page title, section headings (title, h2, heading).
 * - title: sheet, dialog and card titles (subheading, card-title) and labels.
 * - body: long reading text (long), interface text (body) and meta lines (meta).
 * - label: buttons and tabs (label) and small meta (meta). The kicker is never a Material role:
 *   the new look draws no eyebrows (Robert, 14 Dec 2026).
 *
 * @return the Material typography.
 */
fun ghemotocTypography(): Typography = Typography(
    displayLarge = GhemotocTypeScale.display2.toTextStyle(),
    displayMedium = GhemotocTypeScale.display.toTextStyle(),
    displaySmall = GhemotocTypeScale.title.toTextStyle(),
    headlineLarge = GhemotocTypeScale.title.toTextStyle(),
    headlineMedium = GhemotocTypeScale.h2.toTextStyle(),
    headlineSmall = GhemotocTypeScale.heading.toTextStyle(),
    titleLarge = GhemotocTypeScale.subheading.toTextStyle(),
    titleMedium = GhemotocTypeScale.cardTitle.toTextStyle(),
    titleSmall = GhemotocTypeScale.label.toTextStyle(),
    bodyLarge = GhemotocTypeScale.long.toTextStyle(),
    bodyMedium = GhemotocTypeScale.body.toTextStyle(),
    bodySmall = GhemotocTypeScale.meta.toTextStyle(),
    labelLarge = GhemotocTypeScale.label.toTextStyle(),
    labelMedium = GhemotocTypeScale.meta.toTextStyle(),
    labelSmall = GhemotocTypeScale.meta.toTextStyle(),
)
