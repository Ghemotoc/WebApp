/*
 * The Loading state (board X39; APPS-ANDROID-8): grey blocks in the shape of the page, with a light
 * wave running across them, shown only when a load takes longer than about 0.4 seconds.
 * Who calls it: ScreenStateContent, or a screen that draws its own skeleton for one part (a shelf).
 * What it calls next: the generated skeleton colours (GhemotocColors, APPS-2c) and the generated
 * "Loading <page>" text (src/locales appStates.json, APPS-2b; its own file so the website never downloads app-only text).
 *
 * Same rules as the website's skeleton screens (Robert, 10 Dec 2026; src/styles/index.css):
 * the wave runs the other way in right-to-left languages and stops when the phone asks for less
 * motion. Screen readers hear one line, "Loading Home"; the blocks themselves are hidden from them.
 * The blocks fill only the content area, so the bars and tabs stay usable while the page loads.
 */
package tech.ghemotoc.ui.state

import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.unit.LayoutDirection
import kotlinx.coroutines.delay
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__loading
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.LocalGhemotocColors

/** One sweep of the wave, the website's 1.6 s (tmc-skeleton-sweep). */
private const val WAVE_MILLIS = 1600

/** CSS ease-in-out, so the wave moves like the website's. */
private val WaveEasing = CubicBezierEasing(0.42f, 0f, 0.58f, 1f)

/** What every SkeletonBlock inside one placeholder shares: its colours and the wave's position. */
private class SkeletonLook(
    val block: Color,
    val shine: Color,
    /** The wave's progress from 0 to 1, or null when the phone asks for less motion. */
    val wave: State<Float>?,
    val rightToLeft: Boolean,
)

private val LocalSkeletonLook = staticCompositionLocalOf<SkeletonLook?> { null }

/**
 * The Loading state for a page or one part of it.
 *
 * @param pageName what is loading, in the reader's language ("Home", "Library"): screen readers
 *   hear "Loading Home".
 * @param modifier where the placeholder sits; it fills only the content area, never the bars.
 * @param onBox true inside an Isabelline box, where the blocks take the box's edge colour so they
 *   still show (the website's .skeleton inside .box-surface).
 * @param reduceMotion true stops the wave; follows the phone's own setting unless a caller knows
 *   better (a future Less motion switch in Settings › Appearance).
 * @param blocks SkeletonBlocks laid out in the shape of what is coming, so nothing jumps when the
 *   content takes their place.
 */
@Composable
fun LoadingPlaceholder(
    pageName: String,
    modifier: Modifier = Modifier,
    onBox: Boolean = false,
    reduceMotion: Boolean = systemReducesMotion(),
    blocks: @Composable ColumnScope.() -> Unit,
) {
    // Step 1: wait about 0.4 seconds before drawing anything, so a quick load never flashes.
    val shown by produceState(initialValue = false) {
        delay(LOADING_DELAY_MILLIS)
        value = true
    }
    // Step 2: one line for screen readers, said politely once, with every block hidden from them.
    val label = stringResource(Res.string.appStates__loading, pageName)
    Column(
        modifier.clearAndSetSemantics {
            contentDescription = label
            liveRegion = LiveRegionMode.Polite
        },
    ) {
        if (shown) {
            // Step 3: the blocks, all sharing one look and one wave.
            CompositionLocalProvider(LocalSkeletonLook provides rememberSkeletonLook(onBox, reduceMotion)) {
                blocks()
            }
        }
    }
}

/** The colours for this theme and, unless motion is reduced, one running wave for every block. */
@Composable
private fun rememberSkeletonLook(onBox: Boolean, reduceMotion: Boolean): SkeletonLook {
    val colors = LocalGhemotocColors.current
    val rightToLeft = LocalLayoutDirection.current == LayoutDirection.Rtl
    val wave = if (reduceMotion) {
        null
    } else {
        rememberInfiniteTransition(label = "skeleton wave").animateFloat(
            initialValue = 0f,
            targetValue = 1f,
            animationSpec = infiniteRepeatable(tween(WAVE_MILLIS, easing = WaveEasing), RepeatMode.Restart),
            label = "skeleton wave position",
        )
    }
    return SkeletonLook(
        block = if (onBox) colors.skeletonOnBox else colors.skeleton,
        shine = colors.skeletonShine,
        wave = wave,
        rightToLeft = rightToLeft,
    )
}

/**
 * One grey block of a Loading placeholder: give it a size with [modifier] (fillMaxWidth(0.6f) and
 * height(GhemotocSize.placeholderMeta) for a line of text, the cover size for a cover).
 *
 * @param shape 8 dp corners by default, the canvas's text blocks; covers pass 6 dp
 *   (GhemotocRadii.cover) and cards 16 dp (GhemotocRadii.card).
 */
@Composable
fun SkeletonBlock(modifier: Modifier = Modifier, shape: Shape = RoundedCornerShape(GhemotocFixed.cornerPlaceholder)) {
    val look = LocalSkeletonLook.current ?: return
    Box(
        modifier
            .clip(shape)
            .background(look.block)
            .drawBehind { drawWave(look) },
    )
}

/**
 * Draws the band of light at the wave's current place. Reading the wave here, in the draw step,
 * redraws the block each frame without composing it again.
 */
private fun androidx.compose.ui.graphics.drawscope.DrawScope.drawWave(look: SkeletonLook) {
    val progress = look.wave?.value ?: return
    // The band starts one block-width before the block and ends one block-width after it
    // (translateX from -100% to 100%); right to left runs the same path backwards.
    val travel = if (look.rightToLeft) 1f - progress else progress
    val bandStart = (travel * 2f - 1f) * size.width
    val band = Brush.linearGradient(
        0.2f to Color.Transparent,
        0.5f to look.shine,
        0.8f to Color.Transparent,
        // A slight slant, close to the website's 100deg gradient.
        start = Offset(bandStart, 0f),
        end = Offset(bandStart + size.width, size.height * 0.18f),
    )
    drawRect(band)
}
