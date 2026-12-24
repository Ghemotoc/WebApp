/*
 * GhemotocTheme: the website's new look for the apps' Compose screens (APPS-2c, ADR 0017).
 *
 * Who calls it: App() and every screen preview wrap their content in GhemotocTheme { }.
 * What it calls next: Material 3's MaterialTheme, filled from the generated colours
 * (GhemotocColors.kt, from src/styles/tokens.css), so Material components (buttons, the
 * navigation bar, sheets, fields) draw the new look without a colour typed by hand.
 * The mapping below is the one hand-written part: which website token plays which Material role.
 * Type comes from GhemotocTypography.kt (APPS-2g), from the website's type-* styles, in the
 * bundled fonts of GhemotocFonts.kt (APPS-2h).
 */
package tech.ghemotoc.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.LocalTonalElevationEnabled
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf

/** The colours of the look on screen, for tokens Material has no role for (GhemotocTokens.colors.surfaceBox). */
val LocalGhemotocColors = staticCompositionLocalOf<GhemotocColors> { GhemotocLightColors }

/** Short access to the new look's tokens inside GhemotocTheme. */
object GhemotocTokens {
    /** The day or night colours in use. */
    val colors: GhemotocColors
        @Composable get() = LocalGhemotocColors.current

    /** The bundled fonts. */
    val fonts: GhemotocFonts
        @Composable get() = LocalGhemotocFonts.current
}

/**
 * Says which website token plays each Material 3 colour role.
 * - primary: the one raspberry main button a view (--plum-from), white words on it.
 * - secondary: a selected chip or pressed quiet button (--chip-on).
 * - tertiary: links (--link).
 * - background and surface: the page (--paper) with the body text (--ink).
 * - surface containers: the Isabelline boxes (--surface-box), and the matte lilac bars
 *   (--nav-glass) for the navigation bar, which Material draws with surfaceContainer.
 * - outline: the control edge; outlineVariant: dividers.
 * - error: the destructive colour, with the error notice colours as its container.
 * - inverse: the footer band (Revolver by day).
 *
 * @param colors the day or night tokens.
 * Interface text inside it stops growing at 2 times its normal size (TextLimit.kt).
 *
 * @param night true for the dark scheme.
 * @returns the Material colour scheme.
 */
fun ghemotocColorScheme(colors: GhemotocColors, night: Boolean): ColorScheme {
    val base = if (night) darkColorScheme() else lightColorScheme()
    return base.copy(
        primary = colors.plumFrom,
        onPrimary = colors.onPlum,
        primaryContainer = colors.tint,
        onPrimaryContainer = colors.heading,
        secondary = colors.chipOn,
        onSecondary = colors.chipOnText,
        secondaryContainer = colors.tint,
        onSecondaryContainer = colors.heading,
        tertiary = colors.link,
        onTertiary = colors.onPlum,
        background = colors.paper,
        onBackground = colors.ink,
        surface = colors.paper,
        onSurface = colors.ink,
        surfaceVariant = colors.surfaceBox,
        onSurfaceVariant = colors.meta,
        surfaceContainerLowest = colors.paper,
        surfaceContainerLow = colors.surfaceBox,
        surfaceContainer = colors.navGlass,
        surfaceContainerHigh = colors.surfaceBox,
        surfaceContainerHighest = colors.surfaceBox,
        outline = colors.controlBorder,
        outlineVariant = colors.border,
        error = colors.destructive,
        onError = colors.onPlum,
        errorContainer = colors.errorBg,
        onErrorContainer = colors.errorText,
        inverseSurface = colors.footerBand,
        inverseOnSurface = colors.onFooter,
    )
}

/**
 * Wraps content in the new look, by day or at night.
 *
 * Interface text inside it stops growing at 2 times its normal size (TextLimit.kt).
 *
 * @param night true for the night colours; follows the phone's dark mode unless a member picks
 *   otherwise in Settings › Appearance.
 * @param content the screens.
 */
@Composable
fun GhemotocTheme(night: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    val colors = if (night) GhemotocNightColors else GhemotocLightColors
    val fonts = bundledFonts()
    CompositionLocalProvider(
        LocalGhemotocColors provides colors,
        LocalGhemotocFonts provides fonts,
        // Material tints raised white boxes; here a box keeps the colour the tokens give it.
        LocalTonalElevationEnabled provides false,
    ) {
        MaterialTheme(
            colorScheme = ghemotocColorScheme(colors, night),
            typography = ghemotocTypography(fonts),
        ) { WithTextLimit(content = content) }
    }
}
