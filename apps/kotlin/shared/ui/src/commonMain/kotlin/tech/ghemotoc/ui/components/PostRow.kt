/*
 * What someone wrote, as a row: their name, when, and the words under it (S1-E16-23; "Messages take
 * the same row as comments and posts, with no bubbles", Sasha's boards of 23 Dec 2026).
 * Who calls it: a chat's messages and the message requests; forum posts.
 * What it calls next: whatever the screen puts under the words.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The row, with a fine line under it unless it is a list's last.
 *
 * @param name who wrote it.
 * @param time when, short; screen readers hear its full words.
 * @param text the words, or null for a row whose [content] says it all.
 * @param isRemoved the words stand in for something that is gone, so they are quieter.
 * @param after stands beside the time, such as the dots of a post with no buttons under it.
 * @param content stands under the words, such as a card or buttons.
 */
@Composable
internal fun PostRow(
    name: String,
    time: RowEnd?,
    text: String?,
    modifier: Modifier = Modifier,
    isRemoved: Boolean = false,
    after: (@Composable () -> Unit)? = null,
    content: (@Composable ColumnScope.() -> Unit)? = null,
) {
    val colors = GhemotocTokens.colors
    Column(modifier.fillMaxWidth()) {
        Column(Modifier.padding(vertical = GhemotocSpace.medium), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium), verticalAlignment = Alignment.CenterVertically) {
                FactsText(
                    name,
                    Modifier.weight(1f),
                    style = GhemotocText.label,
                    color = colors.heading,
                    // A name stays on one line; "Lia · Writer" takes a second one where it doesn't fit.
                    maxLines = if (FACT_DOT in name) Int.MAX_VALUE else 1,
                )
                if (time != null) {
                    Text(
                        time.text,
                        Modifier.semantics { contentDescription = time.spoken },
                        style = GhemotocText.meta,
                        color = colors.meta,
                    )
                }
                after?.invoke()
            }
            if (!text.isNullOrBlank()) {
                Text(text, Modifier.fillMaxWidth(), style = GhemotocText.body.byItsLetters(), color = if (isRemoved) colors.meta else colors.body)
            }
            content?.invoke(this)
        }
        if (LocalHasLineUnder.current) HorizontalDivider(color = colors.border)
    }
}
