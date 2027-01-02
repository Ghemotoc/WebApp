/*
 * The shape, the size and the words every button shares (S1-E16-17b).
 * Who calls it: MainButton and QuietButton only. A screen uses those two.
 * What it calls next: Material 3's Button, which keeps 48 dp for the finger around a lower button.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonColors
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText

/** How one kind of button looks. @property edge the color of the line around it, or null for none. */
internal class ButtonLook(val colors: ButtonColors, val edge: Color?)

/** True inside a ButtonGroup: the group sets the width, so the words need less room at the sides. */
internal val LocalIsInButtonGroup = staticCompositionLocalOf { false }

/**
 * One button.
 *
 * @param text what it says; it wraps instead of being cut.
 * @param spokenText what a screen reader says instead of [text], or null.
 * @param isResting the button waits for an answer.
 * @param isSmall 36 dp high instead of 44.
 * @param icon a line icon before the words; decoration.
 */
@Composable
internal fun ButtonBody(
    text: String,
    onClick: () -> Unit,
    look: ButtonLook,
    modifier: Modifier,
    spokenText: String?,
    isResting: Boolean,
    isSmall: Boolean,
    icon: ImageVector? = null,
) {
    Button(
        onClick = onClick,
        enabled = !isResting,
        modifier = modifier.heightIn(min = leastHeight(isSmall)),
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = look.edge?.let { BorderStroke(GhemotocFixed.line, it) },
        colors = look.colors,
        // Flat: no button casts a shadow (DoD, design rules).
        elevation = null,
        contentPadding = buttonPadding(isSmall),
    ) {
        if (icon != null) AppIcon(icon, spokenName = null, Modifier.padding(end = GhemotocSpace.small))
        val spoken = if (spokenText == null) Modifier else Modifier.semantics { contentDescription = spokenText }
        Text(
            text,
            spoken,
            style = (if (isSmall) GhemotocText.buttonSmall else GhemotocText.button).centered(),
        )
    }
}

/** A button at the foot of an empty page is a little higher (S1-E16-80). */
@Composable
private fun leastHeight(isSmall: Boolean): Dp = when {
    isSmall -> GhemotocSize.buttonSmall
    LocalButtonPlace.current == ButtonPlace.PageFoot -> GhemotocSize.buttonAtFoot
    else -> GhemotocSize.button
}

/** The room between the edge and the words. */
@Composable
internal fun buttonPadding(isSmall: Boolean = false): PaddingValues = when {
    isSmall -> PaddingValues(horizontal = GhemotocSpace.buttonSidesSmall, vertical = GhemotocSpace.buttonEndsSmall)
    LocalIsInButtonGroup.current ->
        PaddingValues(horizontal = GhemotocSpace.buttonSidesInGroup, vertical = GhemotocSpace.buttonEnds)
    else -> PaddingValues(horizontal = GhemotocSpace.buttonSides, vertical = GhemotocSpace.buttonEnds)
}
