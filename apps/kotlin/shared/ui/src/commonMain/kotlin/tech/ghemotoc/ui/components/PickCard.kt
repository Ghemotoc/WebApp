/*
 * The card at the top of Writing prompts and Character names: one thing by chance, the page's main
 * button, and the two links "Surprise me" and "Help me pick" (S1-E16-83; boards D33 and D36).
 * Who calls it: PromptsScreen and CharacterNamesScreen; HelpStep is a question of "Help me pick" there.
 * What it calls next: whatever the page passes.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__checkConnection
import tech.ghemotoc.ui.resources.names__helper__back
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the two links do.
 *
 * @property surprise brings another one; @property helpWords "Help me pick", or "Start again" after the questions;
 * @property help opens the first question, or null for a card without them; @property hasFailed the last try brought nothing.
 */
internal class PickLinks(
    val surpriseWords: String,
    val surprise: () -> Unit,
    val helpWords: String? = null,
    val help: () -> Unit = {},
    val hasFailed: Boolean = false,
)

/**
 * The card.
 *
 * @param spokenName what a screen reader calls it, such as "Write about this".
 * @param button the main button.
 * @param words what came by chance.
 */
@Composable
internal fun PickCard(spokenName: String, links: PickLinks, button: @Composable () -> Unit, words: @Composable ColumnScope.() -> Unit) {
    ContentCard(
        Modifier.semantics {
            contentDescription = spokenName
            isTraversalGroup = true
        },
        gap = GhemotocSpace.none,
        endsInLink = !links.hasFailed,
    ) {
        words()
        // As wide as the card on a phone; on a tablet it starts where the words do.
        val isWide = hasSideMenu(windowSize())
        ButtonGroup(
            Modifier.padding(top = GhemotocSpace.large, bottom = GhemotocSpace.small),
            fillsColumn = true,
            isBesideCover = isWide,
            buttons = button,
        )
        PickLinkRow(links)
    }
}

/** The links beside each other, or under each other where the line is full. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun PickLinkRow(links: PickLinks) {
    FlowRow(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
        LinkButton(links.surpriseWords, links.surprise, icon = GhemotocIcons.Shuffle)
        if (links.helpWords != null) LinkButton(links.helpWords, links.help)
    }
    if (links.hasFailed) ProblemLine(stringResource(Res.string.appDownload__checkConnection))
}

/**
 * Says what came after a press on "Surprise me" or the last question, for screen readers alone. Nothing is said when the
 * page opens, because it is read from its title then.
 *
 * @param words such as "New name: Ylva", or null before a press.
 */
@Composable
internal fun SaidAfterPress(words: String?) {
    Box(
        Modifier.size(GhemotocFixed.line).semantics {
            liveRegion = LiveRegionMode.Polite
            if (words != null) contentDescription = words
        },
    )
}

/**
 * One question of "Help me pick" in its small window; a press on an answer goes on by itself.
 *
 * @param step "1 of 2"; a new one starts at its top.
 * @param onBack the question before, or null on the first.
 */
@Composable
internal fun HelpStep(
    title: String,
    step: String,
    question: String,
    onClose: () -> Unit,
    onBack: (() -> Unit)?,
    answers: @Composable () -> Unit,
) = WindowPage(title, onClose, contentKey = step) {
    Text(step, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
    SectionTitle(question, Modifier.padding(top = GhemotocSpace.tiny, bottom = GhemotocSpace.medium))
    answers()
    if (onBack != null) LinkButton(stringResource(Res.string.names__helper__back), onBack, Modifier.padding(top = GhemotocSpace.small))
}
