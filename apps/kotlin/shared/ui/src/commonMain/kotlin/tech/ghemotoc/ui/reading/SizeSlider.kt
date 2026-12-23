/*
 * The slider for the size of story text: a small A, the line and a large A (S1-E16-18f; board B04).
 * Who calls it: the reader's text window, and Settings › How chapters look.
 * What it calls next: whatever the screen passes as onSize.
 */
package tech.ghemotoc.ui.reading

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.TextStyle
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.LARGEST_TEXT_SIZE
import tech.ghemotoc.core.rules.SMALLEST_TEXT_SIZE
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.readingSettings__settings__textSize
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The slider.
 *
 * @param size the size in use, in points.
 * @param spokenSize how a screen reader says it.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun SizeSlider(size: Int, spokenSize: String, onSize: (Int) -> Unit) {
    val spokenName = stringResource(Res.string.readingSettings__settings__textSize)
    val smallest = SMALLEST_TEXT_SIZE.toFloat()
    val largest = LARGEST_TEXT_SIZE.toFloat()
    val state = remember {
        SliderState(size.toFloat(), steps = LARGEST_TEXT_SIZE - SMALLEST_TEXT_SIZE - 1, smallest..largest)
    }
    // The size can also change outside the slider, with the phone's own text setting.
    SideEffect { state.value = size.toFloat() }
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        LetterA(GhemotocText.letterSmall)
        Slider(
            state,
            onValueChange = { onSize(it.roundToInt()) },
            modifier = Modifier.weight(1f).semantics {
                contentDescription = spokenName
                stateDescription = spokenSize
            },
            thumb = { Knob() },
            track = { Track((it.value - smallest) / (largest - smallest)) },
        )
        LetterA(GhemotocText.letterLarge)
    }
}

/** The round knob the finger drags, in the main button's raspberry by day and at night. */
@Composable
private fun Knob() = Box(Modifier.size(GhemotocSize.icon).background(GhemotocTokens.colors.plumFrom, CircleShape))

/** The line, filled up to the knob. @param share how much of it is filled, 0 to 1. */
@Composable
private fun Track(share: Float) {
    val colors = GhemotocTokens.colors
    val line = Modifier.height(GhemotocFixed.progressLine).clip(CircleShape)
    Box(line.fillMaxWidth().background(colors.border)) {
        Box(line.fillMaxWidth(share).background(colors.plumFrom))
    }
}

/** The letter at one end; the slider itself is named for screen readers. */
@Composable
private fun LetterA(style: TextStyle) {
    Text(
        "A",
        Modifier.clearAndSetSemantics { },
        style = style,
        color = GhemotocTokens.colors.heading,
    )
}
