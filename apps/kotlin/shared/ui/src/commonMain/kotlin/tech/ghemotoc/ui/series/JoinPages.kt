/*
 * What a book brings to its series: first each item whose name the series has too, then the other
 * items (S1-E16-28; boards E41c and E41b).
 * Who calls it: SeriesScreen, for each book that brings something.
 * What it calls next: SamePairPage and OtherItemsPage; SeriesModel.join() with every answer.
 *
 * Nothing is saved before the last step. Back on the first step leaves the items in the book.
 */
package tech.ghemotoc.ui.series

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import kotlinx.datetime.number
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.JoinBook
import tech.ghemotoc.data.JoinPair
import tech.ghemotoc.data.OtherAnswer
import tech.ghemotoc.data.PairAnswer
import tech.ghemotoc.data.SHEET_LINE
import tech.ghemotoc.data.SeriesChoices
import tech.ghemotoc.data.SeriesJoin
import tech.ghemotoc.data.linesOf
import tech.ghemotoc.data.startingAnswer
import tech.ghemotoc.ui.atlas.roleName
import tech.ghemotoc.ui.atlas.sheetFieldName
import tech.ghemotoc.ui.atlas.withoutLinkMarks
import tech.ghemotoc.ui.components.BottomBar
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.platform.OnSystemBack
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__series__line
import tech.ghemotoc.ui.resources.appAtlas__series__next
import tech.ghemotoc.ui.resources.atlas__series__join__add
import tech.ghemotoc.ui.resources.atlas__series__join__bookName
import tech.ghemotoc.ui.resources.atlas__series__join__failed
import tech.ghemotoc.ui.resources.atlas__series__join__ideaBody
import tech.ghemotoc.ui.resources.atlas__series__join__pair__body
import tech.ghemotoc.ui.resources.atlas__series__join__pair__heading
import tech.ghemotoc.ui.resources.atlas__series__join__pair__role
import tech.ghemotoc.ui.resources.atlas__series__join__pair__tags
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The three ways out for two items with the same name. */
internal enum class PairChoice { Merge, KeepBoth, UseSeries }

/** What the writer picked for one pair. @property bookPicks the keys of the lines to take from the book. */
internal data class PairPick(val choice: PairChoice = PairChoice.Merge, val bookPicks: Set<String> = emptySet())

/** The steps. */
@Composable
internal fun JoinPages(join: SeriesJoin, state: SeriesState, model: SeriesModel, modifier: Modifier) {
    var step by remember { mutableStateOf(0) }
    var picks by remember { mutableStateOf(join.sameName.map { PairPick() }) }
    var others by remember { mutableStateOf(join.others.map(::startingAnswer)) }
    val answers = join.sameName.mapIndexed { place, pair -> answerFor(pair, picks[place], join.book) }
    val pair = join.sameName.getOrNull(step)
    val isLast = pair == null || (step == join.sameName.lastIndex && join.others.isEmpty())
    val goOn = { if (isLast) model.join(SeriesChoices(answers, others)) else step += 1 }
    val goBack = { if (step == 0) model.leaveInBook() else step -= 1 }
    OnSystemBack(goBack)
    val title = if (pair == null) join.book.title else stringResource(Res.string.atlas__series__join__pair__heading, pair.bookItem.name)
    ListPage(
        modifier,
        bar = { ScreenTopBar(title, onBack = goBack) },
        foot = { JoinBar(isLast, state, goOn) },
    ) {
        if (pair == null) {
            OtherItemsPage(others) { changed -> others = others.map { if (it.item == changed.item) changed else it } }
        } else {
            // Each pair is a page of its own, so it starts at its top.
            key(step) {
                SamePairPage(pair, join.book, picks[step]) { pick -> picks = picks.mapIndexed { place, old -> if (place == step) pick else old } }
            }
        }
    }
}

/** "Next" or "Add to the series". */
@Composable
private fun JoinBar(isLast: Boolean, state: SeriesState, onGoOn: () -> Unit) = BottomBar {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        seriesFailure(state.failure, Res.string.atlas__series__join__failed)?.let { ProblemLine(it) }
        val words = if (isLast) Res.string.atlas__series__join__add else Res.string.appAtlas__series__next
        ButtonGroup { MainButton(stringResource(words), onGoOn, isResting = state.isBusy) }
    }
}

/** The answer as the database takes it, with the words the writer reads on the page. */
@Composable
private fun answerFor(pair: JoinPair, pick: PairPick, book: JoinBook): PairAnswer {
    val name = pair.bookItem.name
    val lines = linesOf(pair).filter { it.bookValue.isNotEmpty() }.map { stringResource(Res.string.appAtlas__series__line, lineName(it.key), lineValue(it.key, it.bookValue)) }
    val note = stringResource(Res.string.atlas__series__join__ideaBody, name, book.title, lines.joinToString("\n"))
    val newName = newNameFor(pair, book)
    return when (pick.choice) {
        PairChoice.Merge -> PairAnswer.Merge(pair, pick.bookPicks)
        PairChoice.KeepBoth -> PairAnswer.KeepBoth(pair, newName)
        PairChoice.UseSeries -> PairAnswer.UseSeries(pair, note)
    }
}

/** "Marin (book 3)". */
@Composable
internal fun newNameFor(pair: JoinPair, book: JoinBook): String =
    stringResource(Res.string.atlas__series__join__bookName, pair.bookItem.name, book.number)

/** What a line of an item is called; "" for one this version doesn't know. */
@Composable
internal fun lineName(key: String): String = when (key) {
    ROLE_LINE -> stringResource(Res.string.atlas__series__join__pair__role)
    "body" -> stringResource(Res.string.atlas__series__join__pair__body)
    "tags" -> stringResource(Res.string.atlas__series__join__pair__tags)
    else -> sheetFieldName(key.removePrefix(SHEET_LINE))?.let { stringResource(it) }.orEmpty()
}

/** A role is a word of ours; everything else is the writer's. */
@Composable
internal fun lineValue(key: String, value: String): String = if (key == ROLE_LINE) roleName(value).ifEmpty { value } else withoutLinkMarks(value)

/** The key of the line with a character's role. */
private const val ROLE_LINE = "role"
