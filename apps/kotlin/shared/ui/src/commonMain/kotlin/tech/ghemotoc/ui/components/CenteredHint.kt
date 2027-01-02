/*
 * One quiet line in the middle of the page (S1-E16-23; its own file since S1-E16-24).
 * Who calls it: chats, requests, forum threads and spaces; LineUnderBar stands first on forums, requests,
 * certificates and a class's stories.
 * What it calls next: UnderAppleTitle.kt, for the place of that line under an iPad's tabs.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A quiet line in the middle of the page, or at the left in a form and a small window (S1-E16-81). */
@Composable
internal fun CenteredHint(text: String, modifier: Modifier = Modifier) = FactsText(
    text,
    modifier.fillMaxWidth(),
    style = GhemotocText.meta.asAround(),
    color = GhemotocTokens.colors.meta,
)

/**
 * A quiet line that stands first on a page, right under the top bar: 16 above it and 16 under it (Sasha,
 * 1 Jan 2027). A row brings 8 of its own, so 8 are added here. The PageList or StartPage it stands on
 * says startsWithLine, or an iPad would cut the line.
 */
@Composable
internal fun LineUnderBar(text: String) = Box(Modifier.sentenceUnderAppleTitle()) {
    PageSection(top = GhemotocSpace.large) { CenteredHint(text, Modifier.padding(bottom = GhemotocSpace.small)) }
}
