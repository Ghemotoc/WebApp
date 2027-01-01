/*
 * The four circles under a quote card (S1-E16-39; board X14).
 * Who calls it: QuoteCardWindow.
 * What it calls next: nothing; a tap goes back to the window.
 */
package tech.ghemotoc.ui.quotes

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__pink
import tech.ghemotoc.ui.resources.atlas__connections__map__swatches__yellow
import tech.ghemotoc.ui.resources.sharing__quote__background
import tech.ghemotoc.ui.resources.sharing__quote__colours__lilac
import tech.ghemotoc.ui.resources.sharing__quote__colours__sky
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Pick one color; the picked one has a ring, and a screen reader hears its name and that it is picked. */
@Composable
internal fun QuoteColors(picked: QuoteColor, onPick: (QuoteColor) -> Unit) {
    val groupName = stringResource(Res.string.sharing__quote__background)
    Row(
        Modifier.fillMaxWidth().selectableGroup().semantics { contentDescription = groupName },
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny, Alignment.CenterHorizontally),
    ) {
        QuoteColor.entries.forEach { color -> ColorCircle(color, color == picked) { onPick(color) } }
    }
}

/** One color. */
@Composable
private fun ColorCircle(color: QuoteColor, isPicked: Boolean, onPick: () -> Unit) {
    val name = stringResource(color.word)
    val ring = Modifier.border(GhemotocFixed.lineThick, GhemotocTokens.colors.heading, CircleShape)
    Box(
        Modifier
            .size(GhemotocSize.touch)
            .selectable(selected = isPicked, role = Role.RadioButton, onClick = onPick)
            .semantics { contentDescription = name },
        contentAlignment = Alignment.Center,
    ) {
        Box((if (isPicked) ring else Modifier).padding(GhemotocSpace.tiny)) {
            Box(
                Modifier
                    .size(GhemotocSize.quoteColor)
                    .background(color.paper, CircleShape)
                    .border(GhemotocFixed.line, GhemotocTokens.colors.controlBorder, CircleShape),
            )
        }
    }
}

private val QuoteColor.word
    get() = when (this) {
        QuoteColor.PINK -> Res.string.atlas__connections__map__swatches__pink
        QuoteColor.SKY -> Res.string.sharing__quote__colours__sky
        QuoteColor.YELLOW -> Res.string.atlas__connections__map__swatches__yellow
        QuoteColor.LILAC -> Res.string.sharing__quote__colours__lilac
    }
