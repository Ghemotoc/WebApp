/*
 * The words of one paragraph in a list, and what the picked one means (S1-E16-91). With VoiceOver or
 * TalkBack nobody can press a single word on the page, so the paragraph's own menu opens this window.
 * Who calls it: ReaderPage, over the chapter; ChoosablePart asks for it through PassageChoice.
 * What it calls next: WordLookUp for the answer, and WordAnswer, which says the same as the card.
 */
package tech.ghemotoc.ui.passage

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__lookUpWord
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.words.WordAnswer
import tech.ghemotoc.ui.words.WordLookUp
import tech.ghemotoc.ui.words.WordState
import tech.ghemotoc.ui.words.wordsToLookUp

/**
 * The window, while a part's words are listed. Back leads from a word to the list.
 *
 * @param lookUp null where the story's language has no word list; then nothing shows.
 */
@Composable
internal fun WordsWindow(choice: PassageChoice, lookUp: WordLookUp?) {
    val text = choice.listedText()
    if (lookUp == null || text == null) return
    val words = remember(text) { wordsToLookUp(text) }
    var picked by remember(text) { mutableStateOf<String?>(null) }
    val word = picked
    // As on the card, a found word shows its base form: "keep" for "kept".
    val found = word?.let { (lookUp.stateOf(it) as? WordState.Found)?.meaning?.word }
    WindowPage(
        found ?: word ?: stringResource(Res.string.appReader__lookUpWord),
        onClose = choice::closeList,
        onBack = if (word == null) null else ({ picked = null }),
        contentKey = word,
    ) {
        if (word == null) {
            WordRows(words) { picked = it }
        } else {
            LaunchedEffect(lookUp, word) { lookUp.ask(word) }
            WordAnswer(word, lookUp)
        }
    }
}

/** One row for each word, in the order of the paragraph. */
@Composable
private fun WordRows(words: List<String>, onPick: (String) -> Unit) {
    val look = RowLook(GhemotocText.body, GhemotocTokens.colors.heading, GhemotocText.meta)
    SettingsGroup {
        words.forEach { word -> row { ListRow(word, line = null, look, onOpen = { onPick(word) }) } }
    }
}
