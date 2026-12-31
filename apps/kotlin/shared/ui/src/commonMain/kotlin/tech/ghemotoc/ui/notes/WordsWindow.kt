/*
 * Choosing the lines or the sentences a note is on (S1-E16-36; board B12). Ticks do what a mouse
 * does on the website, so it works with a finger, a keyboard and a screen reader alike.
 * Who calls it: NotesWindow.
 * What it calls next: chosenWords(), which joins the ticked lines.
 */
package tech.ghemotoc.ui.notes

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.AnnotatedString
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.TickRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__done
import tech.ghemotoc.ui.resources.comments__part__pickLines
import tech.ghemotoc.ui.resources.comments__part__pickSentences
import tech.ghemotoc.ui.resources.comments__part__wholeParagraph
import tech.ghemotoc.ui.resources.comments__part__wholeStanza
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The list.
 *
 * @param chosen the words the note is on now.
 * @param onChoose takes the new words, or null for the whole paragraph.
 * @param onClose back to the notes.
 */
@Composable
internal fun WordsWindow(
    lines: List<TextLine>,
    isPoem: Boolean,
    chosen: ChosenWords?,
    onChoose: (ChosenWords?) -> Unit,
    onClose: () -> Unit,
) {
    // Kept as the first and the last place, so a line between two ticked ones is ticked as well.
    var ticked by rememberSaveable { mutableStateOf(tickedLines(lines, chosen).toList()) }
    val title = if (isPoem) Res.string.comments__part__pickLines else Res.string.comments__part__pickSentences
    val whole = if (isPoem) Res.string.comments__part__wholeStanza else Res.string.comments__part__wholeParagraph
    val finish = { words: ChosenWords? ->
        onChoose(words)
        onClose()
    }
    WindowPage(
        stringResource(title),
        onClose,
        onBack = onClose,
        buttons = {
            MainButton(stringResource(Res.string.appLibrary__done), { finish(chosenWords(lines, ticked.toSet(), isPoem)) })
            QuietButton(stringResource(whole), { finish(null) })
        },
    ) {
        Column {
            lines.forEachIndexed { place, line ->
                TickRow(
                    AnnotatedString(line.text),
                    isTicked = place in ticked,
                    onTick = { ticked = tickedAfter(ticked.toSet(), place).toList() },
                    style = GhemotocText.long.copy(color = GhemotocTokens.colors.body),
                    fadesWhenTicked = false,
                )
            }
        }
    }
}
