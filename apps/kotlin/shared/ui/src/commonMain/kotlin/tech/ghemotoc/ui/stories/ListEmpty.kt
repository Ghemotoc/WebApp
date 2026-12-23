/*
 * A list with nothing in it: what happened and the next step (APPS-HUB-5; board X41).
 * Who calls it: Search's results and a full list.
 * What it calls next: nothing; the screen passes the buttons.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The state.
 *
 * @param title what happened; screen readers say it as it appears.
 * @param line what to try, or null.
 * @param buttons the next steps, the main one first.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun ListEmpty(title: String, line: String?, buttons: @Composable () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(Modifier.padding(top = GhemotocSpace.small), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        Box(
            Modifier.size(GhemotocSize.problemBadge).background(colors.tint, RoundedCornerShape(GhemotocRadii.dialog)),
            contentAlignment = Alignment.Center,
        ) {
            Icon(GhemotocIcons.Search, contentDescription = null, Modifier.size(GhemotocSize.iconProblem), tint = colors.heading)
        }
        Text(
            title,
            Modifier.semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            style = GhemotocText.titleMessage,
            color = colors.heading,
        )
        if (line != null) Text(line, style = GhemotocText.body, color = colors.body)
        FlowRow(
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        ) { buttons() }
    }
}
