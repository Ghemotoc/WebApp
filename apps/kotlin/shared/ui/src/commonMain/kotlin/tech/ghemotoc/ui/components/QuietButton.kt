/*
 * The buttons beside the main one: quiet (outlined) and link (words only) (APPS-3f; DoD, design
 * rules, and the canvas's .btn.quiet).
 * Who calls it: Log in, Join free and the Profile tab.
 * What it calls next: Material 3's buttons, coloured by GhemotocTheme.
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
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Material's minimum touch target. */
private val TouchTarget = 48.dp

/**
 * A quiet button.
 *
 * @param text what it says; it wraps at large text.
 * @param onClick what it does.
 * @param isResting true while a press is being answered, or while another email can't be sent yet.
 */
@Composable
fun QuietButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, isResting: Boolean = false) {
    val colors = GhemotocTokens.colors
    OutlinedButton(
        onClick = onClick,
        enabled = !isResting,
        modifier = modifier.heightIn(min = TouchTarget),
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = BorderStroke(1.dp, colors.controlBorder),
        colors = ButtonDefaults.outlinedButtonColors(
            containerColor = colors.field,
            contentColor = colors.heading,
            disabledContentColor = colors.meta,
        ),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
    ) {
        Text(text, style = MaterialTheme.typography.labelLarge, textAlign = TextAlign.Center)
    }
}

/** A button that reads as a link; as tall to the finger as the others. */
@Composable
fun LinkButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier) {
    TextButton(
        onClick = onClick,
        modifier = modifier.heightIn(min = TouchTarget),
        contentPadding = PaddingValues(horizontal = 0.dp, vertical = 12.dp),
        colors = ButtonDefaults.textButtonColors(contentColor = GhemotocTokens.colors.link),
    ) {
        Text(
            text,
            style = MaterialTheme.typography.labelLarge.copy(textDecoration = TextDecoration.Underline),
            textAlign = TextAlign.Start,
        )
    }
}
