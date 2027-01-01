/*
 * One quiet line in the middle of the page (S1-E16-23; its own file since S1-E16-24).
 * Who calls it: chats, requests, forum threads and spaces.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A quiet line in the middle of the page. */
@Composable
internal fun CenteredHint(text: String, modifier: Modifier = Modifier) = FactsText(
    text,
    modifier.fillMaxWidth(),
    style = GhemotocText.meta.centered(),
    color = GhemotocTokens.colors.meta,
)
