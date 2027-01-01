/*
 * A button that is one line icon (APPS-HUB-2; S1-E16-17b; IconButton before).
 * Who calls it: the top bars, text fields, the story's shelf button and rows with a button.
 * What it calls next: AppleBarSpot in Apple's bar. Elsewhere it is drawn here, because Material's
 * icon button is always 48 dp high and would make a 44 dp field on iPhone higher.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * One icon, 24 dp in a place of 48.
 *
 * @param spokenName what a screen reader calls it.
 * @param tint the icon's color.
 * @param isFramed true for a box with an edge, as high as the main button beside it.
 * @param isResting true while a press is being answered.
 */
@Composable
fun IconButton(
    icon: ImageVector,
    spokenName: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    tint: Color = GhemotocTokens.colors.heading,
    isFramed: Boolean = false,
    isResting: Boolean = false,
) {
    // In Apple's bar Apple draws it, from the image with the icon's name.
    LocalAppleBarButtons.current?.let { return AppleBarSpot(it, icon.name, spokenName, onClick, isResting = isResting) }
    IconButtonBox(onClick, modifier, isFramed, isResting) {
        Icon(icon, contentDescription = spokenName, modifier = Modifier.size(GhemotocSize.iconLarge), tint = tint)
    }
}

/** The one main thing to do beside a field, such as Send: the icon on the main button's color. */
@Composable
fun MainIconButton(icon: ImageVector, spokenName: String, onClick: () -> Unit, modifier: Modifier = Modifier, isResting: Boolean = false) {
    Box(
        modifier
            .minimumInteractiveComponentSize()
            .size(GhemotocSize.button)
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .background(MaterialTheme.colorScheme.primary)
            .clickable(enabled = !isResting, role = Role.Button, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Icon(icon, spokenName, Modifier.size(GhemotocSize.iconLarge), tint = MaterialTheme.colorScheme.onPrimary)
    }
}

/** The same place for another drawing, such as the reader's "Aa"; [content] names itself to screen readers. */
@Composable
fun IconButtonBox(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    isFramed: Boolean = false,
    isResting: Boolean = false,
    content: @Composable () -> Unit,
) {
    val shape = RoundedCornerShape(GhemotocRadii.field)
    val place = if (isFramed) {
        val colors = GhemotocTokens.colors
        Modifier
            .minimumInteractiveComponentSize()
            .size(GhemotocSize.button)
            .background(colors.field, shape)
            .border(GhemotocFixed.line, colors.controlBorder, shape)
    } else {
        Modifier.size(GhemotocSize.touch)
    }
    Box(
        modifier.then(place).clip(shape).clickable(enabled = !isResting, role = Role.Button, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) { content() }
}
