/*
 * "Together" on a phone's Home: a row in a box, with its icon and an arrow (S1-E16-55).
 * Who calls it: HomeList, for a member without a menu beside the page.
 * What it calls next: the forums and spaces, through the action it is given.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__nav__together
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The row; the whole box is one button. The arrow stays at every text size, as the word is short. */
@Composable
internal fun TogetherRow(onOpen: () -> Unit) {
    val ink = GhemotocTokens.colors.heading
    Row(
        Modifier.fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .background(GhemotocTokens.colors.surfaceBox)
            .clickable(role = Role.Button, onClick = onOpen)
            .heightIn(min = GhemotocSize.rowShort)
            .padding(horizontal = GhemotocSpace.cardInside, vertical = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(GhemotocIcons.People, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = ink)
        Text(stringResource(Res.string.common__nav__together), Modifier.weight(1f), ink, style = GhemotocText.body)
        ForwardArrow()
    }
}
