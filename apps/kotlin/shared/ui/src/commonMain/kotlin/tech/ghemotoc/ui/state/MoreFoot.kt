/*
 * The foot of a list that goes on (APPS-HUB-5): coming into view, it asks for the next page.
 * Who calls it: Search's results, a full list, a shelf and a Library list, as their last item.
 * What it calls next: the list's own loader, through [onMore].
 */
package tech.ghemotoc.ui.state

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.discovery__seeAll__loadingMore
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * "Loading…" while the next page comes, or Try again when it didn't.
 *
 * @param shownCount how many items the list shows now.
 * @param hasFailed the next page didn't come; the reader asks again, because asking by itself
 *   would repeat without end.
 */
@Composable
fun MoreFoot(shownCount: Int, hasFailed: Boolean, onMore: () -> Unit) {
    // Each page that arrives moves the foot down; only its next sight asks again.
    LaunchedEffect(shownCount) { if (!hasFailed) onMore() }
    Box(
        Modifier.fillMaxWidth().heightIn(min = GhemotocSize.row).padding(vertical = GhemotocSpace.rowEnds),
        contentAlignment = Alignment.CenterStart,
    ) {
        if (hasFailed) {
            QuietButton(stringResource(Res.string.appStates__tryAgain), onClick = onMore)
        } else {
            Text(
                stringResource(Res.string.discovery__seeAll__loadingMore),
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
            )
        }
    }
}
