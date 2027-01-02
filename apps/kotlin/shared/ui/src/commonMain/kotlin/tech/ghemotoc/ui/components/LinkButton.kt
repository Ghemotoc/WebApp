/*
 * A button that is only words, in the link color (APPS-3f; S1-E16-17b).
 * Who calls it: forms, bars, section titles and dialogs with a small way on.
 * What it calls next: nothing; it is drawn here, because Material's text button keeps room at the
 * sides and the words would not start on the page's margin.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * A text link that acts as a button, 48 dp high to the finger.
 *
 * @param text what it says; it wraps at large text instead of being cut.
 * @param color the link color, unless it stands on a colored band or deletes something.
 * @param isResting true while a press is being answered.
 * @param icon a line icon before the words; decoration.
 * @param isCentered true in the middle of a card or a window, so words on two lines are centered too.
 */
@Composable
fun LinkButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    color: Color = GhemotocTokens.colors.link,
    isResting: Boolean = false,
    isCentered: Boolean = false,
    icon: ImageVector? = null,
) {
    val ink = if (isResting) GhemotocTokens.colors.meta else color
    Row(
        modifier
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .clickable(enabled = !isResting, role = Role.Button, onClick = onClick)
            .heightIn(min = GhemotocSize.touch),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (icon != null) AppIcon(icon, spokenName = null, tint = ink)
        val style = if (isCentered) GhemotocText.buttonSmall.centered() else GhemotocText.buttonSmall
        Text(text, style = style, color = ink)
    }
}
