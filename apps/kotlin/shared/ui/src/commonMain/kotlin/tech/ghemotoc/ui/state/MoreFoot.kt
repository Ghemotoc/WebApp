/*
 * The foot of a list that goes on (APPS-HUB-5): coming into view, it asks for the next page.
 * Who calls it: Search's results and a full list, as their last item.
 * What it calls next: PagedLoader.loadMore, through [onMore].
 */
package tech.ghemotoc.ui.state

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.discovery__seeAll__loadingMore
import tech.ghemotoc.ui.theme.GhemotocTokens

/** "Loading…" while the next page comes, or Try again when it didn't. */
@Composable
fun MoreFoot(listed: Listed<*>, onMore: () -> Unit) {
    // Each page that arrives moves the foot down; only its next sight asks again.
    LaunchedEffect(listed.items.size) { if (!listed.hasMoreFailed) onMore() }
    Box(Modifier.fillMaxWidth().heightIn(min = 72.dp).padding(vertical = 12.dp), contentAlignment = Alignment.CenterStart) {
        if (listed.hasMoreFailed) {
            QuietButton(stringResource(Res.string.appStates__tryAgain), onClick = onMore)
        } else {
            Text(
                stringResource(Res.string.discovery__seeAll__loadingMore),
                style = MaterialTheme.typography.bodySmall,
                color = GhemotocTokens.colors.meta,
            )
        }
    }
}
