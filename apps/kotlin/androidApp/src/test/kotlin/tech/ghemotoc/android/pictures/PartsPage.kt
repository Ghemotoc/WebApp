/*
 * One page with every shared button, field and chip in each of its states (S1-E16-17b), so a change
 * to a part is seen in one look. It is never in the app; its words are invented.
 * Who calls it: ScreenPicturesTest.
 * What it calls next: the parts in shared/ui/components.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuChip
import tech.ghemotoc.ui.components.PickField
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. */
@Composable
internal fun PartsPage() {
    Column(
        Modifier.fillMaxSize().background(GhemotocTokens.colors.paper).padding(GhemotocSpace.pageMargin),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        Buttons()
        Chips()
        Fields()
    }
}

/** Two that fit, two that don't, one alone, one pressed, one resting and the small ones. */
@Composable
private fun Buttons() {
    ButtonGroup {
        MainButton("Join free", onClick = {})
        QuietButton("Log in", onClick = {})
    }
    ButtonGroup {
        MainButton("Continue chapter 14 of the story", onClick = {})
        QuietButton("Following", onClick = {}, icon = GhemotocIcons.Check, isSelected = true)
    }
    ButtonGroup { QuietButton("Send again in 0:42", onClick = {}, isResting = true) }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), itemVerticalAlignment = Alignment.CenterVertically) {
        MainButton("Continue", onClick = {}, isSmall = true)
        QuietButton("Unblock", onClick = {}, isSmall = true)
        LinkButton("Contents", onClick = {})
        IconButton(GhemotocIcons.Plus, "Add", onClick = {}, isFramed = true)
    }
}

/** An order, a filter that is on, one that is off and one with an icon. */
@Composable
private fun Chips() = ChipRow {
    MenuChip("Best match", spokenName = "Sort by: Best match", onOpen = {})
    Chip("Completed", isOn = true, onTap = {})
    Chip("Ongoing", isOn = false, onTap = {})
    Chip("Like", isOn = false, icon = GhemotocIcons.Heart, onTap = {})
}

/** Empty, filled with a problem, with buttons inside, picked, and long. */
@Composable
private fun Fields() {
    val back = @Composable { IconButton(GhemotocIcons.ArrowLeft, "Back", onClick = {}) }
    FieldBox("", {}, spokenName = "Search", placeholder = "Stories and writers", leading = back)
    TextField("Email", "reader@", {}, problem = "This address isn't complete.")
    PickField("March", isChosen = true, spokenName = "Month, March", onOpen = {})
    TextField("Details", "Two lines of text that somebody typed in a longer field, to see it wrap.", {}, hint = "2,000 characters at most.", minLines = 3)
}
