/*
 * The other items of a book: each moves to the series or stays in the book (S1-E16-28; board E41b).
 * Who calls it: JoinPages.
 * What it calls next: the shared rows of choices.
 */
package tech.ghemotoc.ui.series

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.JoinKind
import tech.ghemotoc.data.OtherAnswer
import tech.ghemotoc.ui.atlas.withoutLinkMarks
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__series__keep
import tech.ghemotoc.ui.resources.appAtlas__series__move
import tech.ghemotoc.ui.resources.appAtlas__series__moveOrKeep
import tech.ghemotoc.ui.resources.atlas__series__atlas__shared__characters
import tech.ghemotoc.ui.resources.atlas__series__atlas__shared__ideas
import tech.ghemotoc.ui.resources.atlas__series__atlas__shared__world
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The page. @param onChange one answer changed. */
@Composable
internal fun OtherItemsPage(answers: List<OtherAnswer>, onChange: (OtherAnswer) -> Unit) = PageList {
    item(key = "lead") { PageSection { WindowText(stringResource(Res.string.appAtlas__series__moveOrKeep)) } }
    val kinds = listOf(
        JoinKind.CHARACTER to Res.string.atlas__series__atlas__shared__characters,
        JoinKind.ENTRY to Res.string.atlas__series__atlas__shared__world,
        JoinKind.IDEA to Res.string.atlas__series__atlas__shared__ideas,
    )
    kinds.forEach { (kind, title) ->
        val ofKind = answers.filter { it.item.kind == kind }
        if (ofKind.isNotEmpty()) {
            item(key = kind) { PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(title)) } }
            pageRows(ofKind, key = { it.item.id }) { MoveOrKeepRow(it, onChange) }
        }
    }
}

/** The item's name, and Move or Keep at its end. */
@Composable
private fun MoveOrKeepRow(answer: OtherAnswer, onChange: (OtherAnswer) -> Unit) {
    val choices = listOf(
        PickChoice(true, stringResource(Res.string.appAtlas__series__move)),
        PickChoice(false, stringResource(Res.string.appAtlas__series__keep)),
    )
    PickRow(withoutLinkMarks(answer.item.name), choices, answer.isMoving) { onChange(answer.copy(isMoving = it)) }
}
