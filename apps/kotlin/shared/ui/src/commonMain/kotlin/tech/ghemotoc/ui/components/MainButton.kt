/*
 * The one main button of a view: raspberry, 12 dp corners, 48 dp tall (APPS-HUB-1; DoD, design
 * rules, and the canvas's .btn.main).
 * Who calls it: Home, Log in and Join free, and later the story page and the reader.
 * What it calls next: Material 3's Button, coloured by GhemotocTheme.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText

/**
 * A main button.
 *
 * @param text what it says; it wraps at large text instead of being cut.
 * @param onClick what it does.
 * @param spokenText what a screen reader says when [text] alone doesn't name its story; it starts
 *   with the same words, so voice control still finds the button.
 * @param isResting true only while the last press is being answered (DoD: a form's button never
 *   greys out because a field is empty).
 */
@Composable
fun MainButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    spokenText: String? = null,
    isResting: Boolean = false,
) {
    Button(
        onClick = onClick,
        enabled = !isResting,
        modifier = modifier.heightIn(min = GhemotocSize.button),
        shape = RoundedCornerShape(GhemotocRadii.field),
        contentPadding = PaddingValues(horizontal = GhemotocSpace.buttonSides, vertical = GhemotocSpace.buttonEnds),
    ) {
        val spoken = if (spokenText == null) Modifier else Modifier.semantics { contentDescription = spokenText }
        Text(text, modifier = spoken, style = GhemotocText.button, textAlign = TextAlign.Center)
    }
}
