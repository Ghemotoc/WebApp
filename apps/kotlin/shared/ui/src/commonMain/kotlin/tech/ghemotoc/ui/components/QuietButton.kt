/*
 * A quiet button beside the main one: white with a thin edge, 48 dp tall (APPS-HUB-5; DoD, design
 * rules, and the canvas's .btn.quiet).
 * Who calls it: Search, the story lists and the writer's page.
 * What it calls next: Material 3's OutlinedButton.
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
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * A quiet button; its words wrap at large text instead of being cut.
 *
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
    icon: ImageVector? = null,
    isSelected: Boolean? = null,
    spokenText: String? = null,
) {
    val colors = GhemotocTokens.colors
    OutlinedButton(
        onClick = onClick,
        modifier = modifier.heightIn(min = 48.dp).semantics {
            if (isSelected != null) selected = isSelected
        },
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = BorderStroke(1.dp, colors.controlBorder),
        colors = ButtonDefaults.outlinedButtonColors(contentColor = colors.heading),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
    ) {
        if (icon != null) Icon(icon, contentDescription = null, Modifier.padding(end = 8.dp).size(20.dp))
        val spoken = if (spokenText == null) Modifier else Modifier.semantics { contentDescription = spokenText }
        Text(text, spoken, style = MaterialTheme.typography.labelLarge, textAlign = TextAlign.Center)
    }
}
