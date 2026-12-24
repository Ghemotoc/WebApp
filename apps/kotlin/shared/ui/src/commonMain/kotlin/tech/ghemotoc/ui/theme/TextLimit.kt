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

/** The name in a page's top bar grows from 17 to 22, so that a long one isn't cut so early (Sasha, 23 Dec 2026). */
const val LARGEST_BAR_TITLE_SCALE = 22f / 17f

/** The words under the tabs grow from 12 to 16 (Sasha, 23 Dec 2026). */
const val LARGEST_TAB_NAME_SCALE = 16f / 12f

/** The phone's own text scale, before the limit; null outside GhemotocTheme. */
private val LocalPhoneTextScale: ProvidableCompositionLocal<Float?> = compositionLocalOf { null }

/** The scale the person set on the phone, without the limit: for story text only. */
@Composable
fun phoneTextScale(): Float = LocalPhoneTextScale.current ?: LocalDensity.current.fontScale

/**
 * Stops the text inside [content] at the limit. A theme inside a theme, such as the reader's own
 * paper, keeps the phone's scale that the outer one read.
 *
 * @param largest the most the text grows, in times its normal size; less than usual only in a bar,
 *   which has one line for its words.
 */
@Composable
fun WithTextLimit(largest: Float = LARGEST_INTERFACE_TEXT_SCALE, content: @Composable () -> Unit) {
    val density = LocalDensity.current
    CompositionLocalProvider(
        LocalPhoneTextScale provides phoneTextScale(),
        LocalDensity provides withTextLimit(density, largest),
        content = content,
    )
}

/**
 * [density] with its text scale at the limit or under it. Up to the limit it stays the phone's own,
 * because Android lets small text grow more than large text and a new one would lose that.
 */
fun withTextLimit(density: Density, largest: Float = LARGEST_INTERFACE_TEXT_SCALE): Density =
    if (density.fontScale <= largest) density else Density(density.density, largest)

/**
 * The one size for words that stand beside each other, such as the names of the tabs: when one
 * doesn't fit, all of them get smaller together.
 *
 * @param size the size they would like, in pixels.
 * @param widest how wide the longest one is at that size.
 * @param room how wide it may be.
 * @param smallest the size they never go under.
 */
fun sharedTextSize(size: Float, widest: Float, room: Float, smallest: Float): Float =
    if (widest <= room) size else (size * room / widest).coerceAtLeast(smallest)
