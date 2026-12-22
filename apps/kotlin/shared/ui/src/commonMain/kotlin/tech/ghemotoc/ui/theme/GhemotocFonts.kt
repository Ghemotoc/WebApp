/*
 * GhemotocFonts: the website's fonts, bundled in the apps (APPS-2h).
 *
 * Who calls it: GhemotocTheme loads them once and hands them to every screen; GhemotocTypography.kt
 * picks the family for each style; the drawn covers use the writer's title font.
 * What it calls next: the font files in composeResources/font, through the generated Res class.
 *
 * The files are the same open fonts the website uses (SIL Open Font License 1.1; the licence texts
 * ship with the app in composeResources/files/font-licences). They come from the
 * @expo-google-fonts packages, which hold Google Fonts' full files, so every Romanian, Nordic,
 * Greek and Cyrillic letter in them is there. Any other script falls back to the phone's own font.
 * Only the weights the new look draws are here: 400 and 600, plus Funnel Display 700 (the wordmark).
 */
package tech.ghemotoc.ui.theme

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import org.jetbrains.compose.resources.Font
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.funnel_display_bold
import tech.ghemotoc.ui.resources.funnel_display_semibold
import tech.ghemotoc.ui.resources.inter_regular
import tech.ghemotoc.ui.resources.inter_semibold
import tech.ghemotoc.ui.resources.literata_italic
import tech.ghemotoc.ui.resources.literata_regular
import tech.ghemotoc.ui.resources.literata_semibold
import tech.ghemotoc.ui.resources.playwrite_cuba_regular

/**
 * The font families, by what they are for.
 *
 * @property heading Literata: headings.
 * @property body Inter: every interface text.
 * @property story Literata: story text in the reader and editor.
 * @property display Funnel Display: the wordmark (700), and cover titles when the writer picks it.
 * @property handwriting Playwrite Cuba: cover titles when the writer picks it.
 */
@Immutable
data class GhemotocFonts(
    val heading: FontFamily,
    val body: FontFamily,
    val story: FontFamily,
    val display: FontFamily,
    val handwriting: FontFamily,
) {
    /** The family for a role of the type scale. */
    fun forRole(role: GhemotocFontRole): FontFamily = when (role) {
        GhemotocFontRole.Heading -> heading
        GhemotocFontRole.Body -> body
        GhemotocFontRole.Story -> story
    }
}

/** The phone's own nearest fonts, for text drawn outside GhemotocTheme (a preview of one piece). */
private val phoneFonts = GhemotocFonts(
    heading = FontFamily.Serif,
    body = FontFamily.SansSerif,
    story = FontFamily.Serif,
    display = FontFamily.SansSerif,
    handwriting = FontFamily.Cursive,
)

/** The fonts in use; read them as GhemotocTokens.fonts. */
val LocalGhemotocFonts = staticCompositionLocalOf { phoneFonts }

/** Loads the bundled fonts. GhemotocTheme calls it; screens read GhemotocTokens.fonts. */
@Composable
internal fun bundledFonts(): GhemotocFonts {
    val literata = FontFamily(
        Font(Res.font.literata_regular, FontWeight.Normal),
        Font(Res.font.literata_italic, FontWeight.Normal, FontStyle.Italic),
        Font(Res.font.literata_semibold, FontWeight.SemiBold),
    )
    val inter = FontFamily(
        Font(Res.font.inter_regular, FontWeight.Normal),
        Font(Res.font.inter_semibold, FontWeight.SemiBold),
    )
    val funnelDisplay = FontFamily(
        Font(Res.font.funnel_display_semibold, FontWeight.SemiBold),
        Font(Res.font.funnel_display_bold, FontWeight.Bold),
    )
    return GhemotocFonts(
        heading = literata,
        body = inter,
        story = literata,
        display = funnelDisplay,
        handwriting = FontFamily(Font(Res.font.playwrite_cuba_regular, FontWeight.Normal)),
    )
}
