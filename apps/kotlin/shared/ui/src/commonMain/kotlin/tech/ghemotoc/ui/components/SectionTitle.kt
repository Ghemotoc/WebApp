/*
 * A section's name, with how many it holds and an arrow when it opens the whole list
 * (S1-E16-17a; Sasha's part SectionTitle).
 * Who calls it: every page with sections, and the shelves.
 * What it calls next: whatever the screen passes as onOpen.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The name alone; screen readers can jump to it. */
@Composable
fun SectionTitle(title: String, modifier: Modifier = Modifier) {
    Text(
        text = title,
        modifier = modifier.fillMaxWidth().semantics { heading() },
        style = GhemotocText.titleSection,
        color = GhemotocTokens.colors.heading,
    )
}

/**
 * The name, how many and an arrow; the whole line opens the list.
 *
 * It is as tall as a finger needs, so its words stand 12 from its top and foot: a page puts less
 * room above it than above a name alone.
 *
 * @param count how many the list holds, or null when nobody has counted.
 */
@Composable
fun SectionTitle(title: String, count: String?, onOpen: () -> Unit, modifier: Modifier = Modifier) {
    Row(
        modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onOpen)
            .heightIn(min = GhemotocSize.touch)
            .semantics { heading() },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            Modifier.weight(1f),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            // The name gives way first, so a long one never pushes the count off the line.
            Text(title, Modifier.weight(1f, fill = false), style = GhemotocText.titleSection, color = GhemotocTokens.colors.heading)
            if (count != null) Text(count, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        }
        if (!hasLargeText()) ForwardArrow()
    }
}
