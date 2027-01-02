/*
 * What a selected word means, over the buttons for selected words (S1-E4-18b; boards B12 to B12e, B30).
 * Who calls it: PassageBar, when exactly one word is selected; WordsWindow, for a word picked from a list.
 * What it calls next: WordLookUp for the answer; the two links open in the browser.
 *
 * Every definition names its source and its licence (Laura, 1 Jan 2027).
 */
package tech.ghemotoc.ui.words

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onPlaced
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.WordMeaningResponse
import tech.ghemotoc.core.api.WordMeaningResponse.GroupsItem.Kind
import tech.ghemotoc.data.WordList
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__close
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.wordMeaning__adjective
import tech.ghemotoc.ui.resources.wordMeaning__adverb
import tech.ghemotoc.ui.resources.wordMeaning__basedOn
import tech.ghemotoc.ui.resources.wordMeaning__failed
import tech.ghemotoc.ui.resources.wordMeaning__looking
import tech.ghemotoc.ui.resources.wordMeaning__none
import tech.ghemotoc.ui.resources.wordMeaning__noun
import tech.ghemotoc.ui.resources.wordMeaning__verb
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LocalGhemotocColors

/**
 * The word with its meanings.
 *
 * @param word as it is selected; a found word shows its base form.
 * @param onClose ends the selection.
 * @param modifier its room; what doesn't fit scrolls.
 */
@Composable
internal fun WordMeanings(word: String, lookUp: WordLookUp, onClose: () -> Unit, modifier: Modifier = Modifier) {
    val state = lookUp.stateOf(word)
    val found = (state as? WordState.Found)?.meaning
    // One kind of word stands beside the word; two stand over their own meanings.
    val onlyKind = found?.groups?.singleOrNull()?.kind
    Column(modifier) {
        WordHead(found?.word ?: word, onlyKind, onClose)
        val lines = remember(word, state) { LinesOnCard() }
        Column(
            Modifier
                .endsInALine(lines, GhemotocSize.wordMeanings)
                .verticalScroll(rememberScrollState())
                .onPlaced { lines.page = it }
                .padding(start = GhemotocSpace.large, end = GhemotocSpace.large, bottom = GhemotocSpace.medium)
                // Read out once, when the answer is there.
                .semantics(mergeDescendants = found == null) { liveRegion = LiveRegionMode.Polite },
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        ) {
            CardText(state, word, lookUp, lines)
        }
    }
}

/**
 * The same answer without the card's head, for a window that has the word as its name (S1-E16-91).
 *
 * @param word as it stands in the story.
 */
@Composable
internal fun WordAnswer(word: String, lookUp: WordLookUp) {
    val state = lookUp.stateOf(word)
    val lines = remember(word, state) { LinesOnCard() }
    Column(
        // Read out once, when the answer is there.
        Modifier.semantics(mergeDescendants = state !is WordState.Found) { liveRegion = LiveRegionMode.Polite },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        // The kind always stands over its meanings here, because the window's name has no room for it.
        CardText(state, word, lookUp, lines, alwaysHasKinds = true)
    }
}

/** What the card says in each [state]. @param lines learns where the meanings stand. */
@Composable
private fun CardText(state: WordState, word: String, lookUp: WordLookUp, lines: LinesOnCard, alwaysHasKinds: Boolean = false) {
    when (state) {
        WordState.JustAsked -> Unit
        WordState.Looking -> WordLine(stringResource(Res.string.wordMeaning__looking))
        WordState.NotFound -> WordLine(stringResource(Res.string.wordMeaning__none))
        WordState.Failed -> {
            // On one line; in large text the link goes under the sentence.
            FlowRow(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), itemVerticalAlignment = Alignment.CenterVertically) {
                WordLine(stringResource(Res.string.wordMeaning__failed))
                LinkButton(stringResource(Res.string.appStates__tryAgain), onClick = { lookUp.ask(word) })
            }
        }
        is WordState.Found -> {
            MeaningLines(state.meaning, hasKinds = alwaysHasKinds || state.meaning.groups.size > 1, lines)
            SourceLine(lookUp.list)
        }
    }
}

/** The word, its kind and the cross. */
@Composable
private fun WordHead(word: String, kind: Kind?, onClose: () -> Unit) {
    Row(Modifier.padding(start = GhemotocSpace.large), verticalAlignment = Alignment.CenterVertically) {
        FlowRow(Modifier.weight(1f), Arrangement.spacedBy(GhemotocSpace.small), itemVerticalAlignment = Alignment.CenterVertically) {
            Text(word, Modifier.semantics { heading() }, style = GhemotocText.titleWord, color = GhemotocTokens.colors.heading)
            kind?.let { KindOfWord(it) }
        }
        IconButton(GhemotocIcons.Close, stringResource(Res.string.appLibrary__close), onClose)
    }
}

/** "noun" and the other three. */
@Composable
private fun KindOfWord(kind: Kind, modifier: Modifier = Modifier) {
    val name = when (kind) {
        Kind.NOUN -> Res.string.wordMeaning__noun
        Kind.VERB -> Res.string.wordMeaning__verb
        Kind.ADJECTIVE -> Res.string.wordMeaning__adjective
        Kind.ADVERB -> Res.string.wordMeaning__adverb
    }
    Text(stringResource(name), modifier, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}

/** One plain sentence, in the color of a text to read and not of a small fact (Sasha, 2 Jan 2027). */
@Composable
private fun WordLine(text: String, modifier: Modifier = Modifier, onMeasured: (TextLayoutResult) -> Unit = {}) {
    val colors = LocalGhemotocColors.current
    val color = if (colors === GhemotocNightColors) colors.storyInk else colors.ink
    Text(text, modifier, style = GhemotocText.body, color = color, onTextLayout = onMeasured)
}

/** The numbered meanings, counted through over the kinds. */
@Composable
private fun MeaningLines(meaning: WordMeaningResponse, hasKinds: Boolean, lines: LinesOnCard) {
    var number = 0
    // The numbers stand in a column that grows with the text, so the meanings start under each other.
    val numberWidth = GhemotocSpace.large * LocalDensity.current.fontScale
    meaning.groups.forEach { group ->
        // The second kind stands a little further from the meanings above it.
        if (hasKinds) KindOfWord(group.kind, Modifier.padding(top = if (number == 0) GhemotocSpace.none else GhemotocSpace.small))
        group.meanings.forEach { text ->
            number += 1
            Row(Modifier.semantics(mergeDescendants = true) { }, Arrangement.spacedBy(GhemotocSpace.small)) {
                Text("$number.", Modifier.width(numberWidth), style = GhemotocText.body, color = GhemotocTokens.colors.meta)
                var measured by remember(text) { mutableStateOf<TextLayoutResult?>(null) }
                WordLine(text, Modifier.notedIn(lines, text) { measured }, onMeasured = { measured = it })
            }
        }
    }
}

/** "Open English WordNet, based on Princeton WordNet, CC BY 4.0", with two links. */
@Composable
private fun SourceLine(list: WordList) {
    val basis = stringResource(Res.string.wordMeaning__basedOn)
    val look = TextLinkStyles(SpanStyle(textDecoration = TextDecoration.Underline))
    val line = buildAnnotatedString {
        withLink(LinkAnnotation.Url(list.address, look)) { append(list.name) }
        append(", $basis, ")
        // The licence's name never breaks over two lines (Sasha, 2 Jan 2027).
        withLink(LinkAnnotation.Url(list.licenseAddress, look)) { append(list.license.replace(' ', NO_BREAK)) }
    }
    Text(line, Modifier.padding(top = GhemotocSpace.tiny), style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}

/** A space that keeps the words beside it on one line. */
private const val NO_BREAK = '\u00A0'
