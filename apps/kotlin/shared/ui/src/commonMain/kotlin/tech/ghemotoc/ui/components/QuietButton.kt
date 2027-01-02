/*
 * The button beside the main one: a field-colored box with an edge (APPS-3f; S1-E16-17b).
 * Who calls it: every screen with a second action.
 * What it calls next: ButtonBody, which every button shares.
 */
package tech.ghemotoc.ui.components

import androidx.compose.material3.ButtonDefaults
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * A quiet button; its words wrap at large text instead of being cut.
 *
 * @param text what it says.
 * @param onClick what it does.
 * @param isResting true while a press is being answered, or while another email can't be sent yet.
 * @param icon a line icon before the words; decoration.
 * @param isSelected true or false for a button that stays pressed, such as Following; pressed, it
 *   takes the colors of a selected chip. Null for a button that only acts.
 * @param spokenText what a screen reader says when the words alone aren't enough.
 * @param isSmall the lower button of a card or a row.
 */
@Composable
fun QuietButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    isResting: Boolean = false,
    icon: ImageVector? = null,
    isSelected: Boolean? = null,
    spokenText: String? = null,
    isSmall: Boolean = false,
) {
    val state = if (isSelected == null) Modifier else Modifier.semantics { selected = isSelected }
    ButtonBody(text, onClick, quietLook(isPressed = isSelected == true), modifier.then(state), spokenText, isResting, isSmall, icon)
}

/** The colors by day and at night. @param isPressed the button stays pressed. */
@Composable
private fun quietLook(isPressed: Boolean): ButtonLook {
    val colors = GhemotocTokens.colors
    // At the foot of an empty page it is only a line in ink on the page's color (S1-E16-80).
    val isAtFoot = LocalButtonPlace.current == ButtonPlace.PageFoot
    val fill = when {
        isPressed -> colors.chipOn
        isAtFoot -> Color.Transparent
        else -> colors.field
    }
    return ButtonLook(
        ButtonDefaults.buttonColors(
            containerColor = fill,
            contentColor = if (isPressed) colors.chipOnText else colors.heading,
            disabledContainerColor = fill,
            disabledContentColor = if (isPressed) colors.chipOnText else colors.meta,
        ),
        edge = when {
            isPressed -> colors.chipOn
            isAtFoot -> colors.heading
            else -> colors.controlBorder
        },
    )
}
