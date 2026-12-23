/*
 * A quiet button beside the main one: white with a thin edge, 48 dp tall (APPS-HUB-5; DoD, design
 * rules, and the canvas's .btn.quiet).
 * Who calls it: Search and the story lists, and later other pages with a second action.
 * What it calls next: Material 3's OutlinedButton.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A quiet button; its words wrap at large text instead of being cut. */
@Composable
fun QuietButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val colors = GhemotocTokens.colors
    OutlinedButton(
        onClick = onClick,
        modifier = modifier.heightIn(min = 48.dp),
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = BorderStroke(1.dp, colors.controlBorder),
        colors = ButtonDefaults.outlinedButtonColors(contentColor = colors.heading),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
    ) {
        Text(text, style = MaterialTheme.typography.labelLarge, textAlign = TextAlign.Center)
    }
}
