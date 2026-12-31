/*
 * A heading with a link at its end, such as "Look and voice" and "Edit" (S1-E16-26; shared since S1-E16-39).
 * Who calls it: a character's page in the Atlas, and Together for "Spaces" and "Find a space".
 * What it calls next: SectionTitle and LinkButton.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics

/**
 * A heading with a link beside it, such as "Look and voice" and "Edit". At large text the link
 * stands under the heading.
 *
 * @param spoken what a screen reader says for the link when its words alone aren't enough.
 */
@Composable
internal fun HeadingWithLink(title: String, link: String, spoken: String = link, onOpen: () -> Unit) {
    val button = @Composable { LinkButton(link, onOpen, Modifier.semantics { contentDescription = spoken }) }
    if (hasLargeText()) {
        Column {
            SectionTitle(title)
            button()
        }
    } else {
        Row(verticalAlignment = Alignment.CenterVertically) {
            SectionTitle(title, Modifier.weight(1f))
            button()
        }
    }
}
