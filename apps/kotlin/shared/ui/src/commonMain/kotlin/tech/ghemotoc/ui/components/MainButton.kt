/*
 * The one main button of a view: raspberry with 12 dp corners (APPS-HUB-1; S1-E16-17b).
 * Who calls it: every screen with a main action, inside a ButtonGroup when it stands alone on the
 * page or beside a quiet button.
 * What it calls next: ButtonBody, which every button shares.
 */
package tech.ghemotoc.ui.components

import androidx.compose.material3.ButtonDefaults
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector

/**
 * A main button.
 *
 * @param text what it says; it wraps at large text instead of being cut.
 * @param onClick what it does.
 * @param spokenText what a screen reader says when [text] alone doesn't name its story; it starts
 *   with the same words, so voice control still finds the button.
 * @param isResting true only while the last press is being answered (DoD: a form's button never
 *   greys out because a field is empty).
 * @param isSmall the lower button of a card or a row.
 * @param icon a line icon before the words; decoration.
 */
@Composable
fun MainButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    spokenText: String? = null,
    isResting: Boolean = false,
    isSmall: Boolean = false,
    icon: ImageVector? = null,
) {
    val look = ButtonLook(ButtonDefaults.buttonColors(), edge = null)
    ButtonBody(text, onClick, look, modifier, spokenText, isResting, isSmall, icon)
}
