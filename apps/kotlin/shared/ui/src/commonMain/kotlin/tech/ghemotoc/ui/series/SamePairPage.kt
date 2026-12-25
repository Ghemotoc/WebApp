/*
 * Two items with the same name, side by side, and what to do with them (S1-E16-28; board E41c).
 * Who calls it: JoinPages.
 * What it calls next: linesOf() in SeriesJoin; the shared rows of choices.
 */
package tech.ghemotoc.ui.series

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.JoinBook
import tech.ghemotoc.data.JoinLine
import tech.ghemotoc.data.JoinPair
import tech.ghemotoc.data.linesOf
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__series__inSeries
import tech.ghemotoc.ui.resources.atlas__series__join__pair__bookSide
import tech.ghemotoc.ui.resources.atlas__series__join__pair__choiceLegend
import tech.ghemotoc.ui.resources.atlas__series__join__pair__keepBoth
import tech.ghemotoc.ui.resources.atlas__series__join__pair__keepBothHint
import tech.ghemotoc.ui.resources.atlas__series__join__pair__lead
import tech.ghemotoc.ui.resources.atlas__series__join__pair__merge
import tech.ghemotoc.ui.resources.atlas__series__join__pair__mergeHint
import tech.ghemotoc.ui.resources.atlas__series__join__pair__noLines
import tech.ghemotoc.ui.resources.atlas__series__join__pair__pickBook
import tech.ghemotoc.ui.resources.atlas__series__join__pair__pickLegend
import tech.ghemotoc.ui.resources.atlas__series__join__pair__pickSeries
import tech.ghemotoc.ui.resources.atlas__series__join__pair__seriesSide
import tech.ghemotoc.ui.resources.atlas__series__join__pair__useSeries
import tech.ghemotoc.ui.resources.atlas__series__join__pair__useSeriesHint
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. */
@Composable
internal fun SamePairPage(pair: JoinPair, book: JoinBook, pick: PairPick, onPick: (PairPick) -> Unit) = PageList {
    val lines = linesOf(pair)
    item(key = "lead") { PageSection { WindowText(stringResource(Res.string.atlas__series__join__pair__lead, pair.bookItem.name)) } }
    item(key = "series") {
        val from = pair.seriesItem.bookNumber
        val title = if (from == null) stringResource(Res.string.appAtlas__series__inSeries) else stringResource(Res.string.atlas__series__join__pair__seriesSide, from)
        Side(title, lines.map { it.key to it.seriesValue })
    }
    item(key = "book") { Side(stringResource(Res.string.atlas__series__join__pair__bookSide, book.title), lines.map { it.key to it.bookValue }) }
    item(key = "choices") {
        PageSection(top = GhemotocSpace.section) {
            Column {
                SectionTitle(stringResource(Res.string.atlas__series__join__pair__choiceLegend))
                ChoiceRows(PairChoice.entries, pick.choice, nameOf = { choiceName(it) }, hintOf = { choiceHint(it, pair, book) }) { onPick(pick.copy(choice = it)) }
            }
        }
    }
    if (pick.choice == PairChoice.Merge) {
        items(lines.filter { it.differs }, key = { it.key }) { line ->
            WhichStays(line, isFromBook = line.key in pick.bookPicks) { isFromBook ->
                onPick(pick.copy(bookPicks = if (isFromBook) pick.bookPicks + line.key else pick.bookPicks - line.key))
            }
        }
    }
}

/** What one side says. @param lines each line's key and value. */
@Composable
private fun Side(title: String, lines: List<Pair<String, String>>) = PageSection(top = GhemotocSpace.section) {
    Column {
        SectionTitle(title)
        val filled = lines.filter { (_, value) -> value.isNotEmpty() }
        if (filled.isEmpty()) HintLine(stringResource(Res.string.atlas__series__join__pair__noLines))
        Column(Modifier.padding(top = GhemotocSpace.tiny), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            filled.forEach { (key, value) ->
                Column {
                    FieldLabel(lineName(key))
                    Text(lineValue(key, value), style = GhemotocText.body, color = GhemotocTokens.colors.body)
                }
            }
        }
    }
}

@Composable
private fun choiceName(choice: PairChoice): String = stringResource(
    when (choice) {
        PairChoice.Merge -> Res.string.atlas__series__join__pair__merge
        PairChoice.KeepBoth -> Res.string.atlas__series__join__pair__keepBoth
        PairChoice.UseSeries -> Res.string.atlas__series__join__pair__useSeries
    },
)

@Composable
private fun choiceHint(choice: PairChoice, pair: JoinPair, book: JoinBook): String {
    val name = pair.bookItem.name
    return when (choice) {
        PairChoice.Merge -> stringResource(Res.string.atlas__series__join__pair__mergeHint, name)
        PairChoice.KeepBoth -> stringResource(Res.string.atlas__series__join__pair__keepBothHint, name, newNameFor(pair, book))
        PairChoice.UseSeries -> stringResource(Res.string.atlas__series__join__pair__useSeriesHint, name)
    }
}

/** A line both sides fill in differently: the series' value stays unless the writer takes the book's. */
@Composable
private fun WhichStays(line: JoinLine, isFromBook: Boolean, onPick: (Boolean) -> Unit) = PageSection(top = GhemotocSpace.section) {
    Column {
        SectionTitle(stringResource(Res.string.atlas__series__join__pair__pickLegend, lineName(line.key)))
        ChoiceRows(
            listOf(false, true),
            isFromBook,
            nameOf = { fromBook ->
                if (fromBook) {
                    stringResource(Res.string.atlas__series__join__pair__pickBook, lineValue(line.key, line.bookValue))
                } else {
                    stringResource(Res.string.atlas__series__join__pair__pickSeries, lineValue(line.key, line.seriesValue))
                }
            },
            onPick = onPick,
        )
    }
}
