/*
 * How far text follows the phone's own text setting (S1-E16-19; Sasha's rules, "Largest text",
 * 23 Dec 2026). Interface text grows to 2 times its normal size and then stops, on both phones. WCAG
 * 2.2 asks for 2 times (1.4.4), so the limit must never be lower. Story text has no limit.
 *
 * Who calls it: GhemotocTheme sets the limit once for every screen; the reader's text style asks for
 * the phone's own scale.
 * What it calls next: Compose's Density, which turns text sizes into pixels.
 */
package tech.ghemotoc.ui.theme

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.ProvidableCompositionLocal
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density

/** The most interface text grows, in times its normal size. */
const val LARGEST_INTERFACE_TEXT_SCALE = 2f

/** The phone's own text scale, before the limit; null outside GhemotocTheme. */
private val LocalPhoneTextScale: ProvidableCompositionLocal<Float?> = compositionLocalOf { null }

/** The scale the person set on the phone, without the limit: for story text only. */
@Composable
fun phoneTextScale(): Float = LocalPhoneTextScale.current ?: LocalDensity.current.fontScale

/**
 * Stops the text inside [content] at the limit. A theme inside a theme, such as the reader's own
 * paper, keeps the phone's scale that the outer one read.
 */
@Composable
internal fun WithTextLimit(content: @Composable () -> Unit) {
    val density = LocalDensity.current
    CompositionLocalProvider(
        LocalPhoneTextScale provides phoneTextScale(),
        LocalDensity provides withTextLimit(density),
        content = content,
    )
}

/**
 * [density] with its text scale at the limit or under it. Up to the limit it stays the phone's own,
 * because Android lets small text grow more than large text and a new one would lose that.
 */
fun withTextLimit(density: Density): Density =
    if (density.fontScale <= LARGEST_INTERFACE_TEXT_SCALE) density else Density(density.density, LARGEST_INTERFACE_TEXT_SCALE)
