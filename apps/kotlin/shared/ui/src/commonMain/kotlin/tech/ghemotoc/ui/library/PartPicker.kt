/*
 * Shelves, Lists and History side by side at the top of the Library (APPS-LIB-1; board C01).
 * Who calls it: LibraryScreen.
 * What it calls next: whatever the screen passes as onPick.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__lists
import tech.ghemotoc.ui.resources.library__tabs__history
import tech.ghemotoc.ui.resources.library__tabs__shelves
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The Library's three parts. */
internal enum class LibraryPart(val title: StringResource) {
    Shelves(Res.string.library__tabs__shelves),
    Lists(Res.string.appLibrary__lists),
    History(Res.string.library__tabs__history),
}

/** The three choices, equally wide; screen readers say which one is selected. */
@Composable
internal fun PartPicker(picked: LibraryPart, onPick: (LibraryPart) -> Unit) {
    val track = RoundedCornerShape(GhemotocRadii.field)
    Row(
        Modifier
            .fillMaxWidth()
            .background(GhemotocTokens.colors.surfaceBox, track)
            .padding(2.dp)
            // The three stay equally tall when large text wraps one of them.
            .height(IntrinsicSize.Max)
            .selectableGroup(),
    ) {
        LibraryPart.entries.forEach { part ->
            PartChoice(part, isPicked = part == picked, onPick = { onPick(part) }, Modifier.weight(1f).fillMaxHeight())
        }
    }
}

/** One choice; the picked one stands on the inner box colour, in the heading's colour. */
@Composable
private fun PartChoice(part: LibraryPart, isPicked: Boolean, onPick: () -> Unit, modifier: Modifier) {
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(10.dp)
    val fill = if (isPicked) Modifier.background(colors.surfaceBoxInner) else Modifier
    Box(
        modifier
            .clip(shape)
            .then(fill)
            .selectable(selected = isPicked, role = Role.Tab, onClick = onPick)
            .heightIn(min = 48.dp)
            .padding(horizontal = 4.dp, vertical = 8.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            stringResource(part.title),
            style = if (isPicked) MaterialTheme.typography.labelLarge else MaterialTheme.typography.bodyMedium,
            color = if (isPicked) colors.heading else colors.body,
            textAlign = TextAlign.Center,
        )
    }
}
