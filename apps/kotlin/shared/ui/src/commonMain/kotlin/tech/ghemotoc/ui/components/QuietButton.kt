/*
 * The buttons beside the main one: quiet (outlined) and link (words only) (APPS-3f; DoD, design
 * rules, and the canvas's .btn.quiet).
 * Who calls it: Log in, Join free, Profile, Search, the story lists and the writer's page.
 * What it calls next: Material 3's buttons, coloured by GhemotocTheme.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * A quiet button; its words wrap at large text instead of being cut.
 *
 * @param text what it says.
 * @param onClick what it does.
 * @param isResting true while a press is being answered, or while another email can't be sent yet.
 * @param icon a line icon before the words; decoration.
 * @param isSelected true or false for a button that stays pressed, such as Following; null for a
 *   button that only acts.
 * @param spokenText what a screen reader says when the words alone aren't enough.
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
) {
    val colors = GhemotocTokens.colors
    OutlinedButton(
        onClick = onClick,
        enabled = !isResting,
        modifier = modifier.heightIn(min = GhemotocSize.button).semantics {
            if (isSelected != null) selected = isSelected
        },
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = BorderStroke(GhemotocFixed.line, colors.controlBorder),
        colors = ButtonDefaults.outlinedButtonColors(
            containerColor = colors.field,
            contentColor = colors.heading,
            disabledContentColor = colors.meta,
        ),
        contentPadding = PaddingValues(horizontal = GhemotocSpace.buttonSides, vertical = GhemotocSpace.buttonEnds),
    ) {
        if (icon != null) Icon(icon, contentDescription = null, Modifier.padding(end = GhemotocSpace.small).size(GhemotocSize.icon))
        val spoken = if (spokenText == null) Modifier else Modifier.semantics { contentDescription = spokenText }
        Text(text, spoken, style = GhemotocText.button, textAlign = TextAlign.Center)
    }
}

/** A button that reads as a link; as tall to the finger as the others. */
@Composable
fun LinkButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier) {
    TextButton(
        onClick = onClick,
        modifier = modifier.heightIn(min = GhemotocSize.button),
        contentPadding = PaddingValues(horizontal = GhemotocSpace.none, vertical = GhemotocSpace.buttonEnds),
        colors = ButtonDefaults.textButtonColors(contentColor = GhemotocTokens.colors.link),
    ) {
        Text(
            text,
            style = GhemotocText.buttonSmall.copy(textDecoration = TextDecoration.Underline),
            textAlign = TextAlign.Start,
        )
    }
}
