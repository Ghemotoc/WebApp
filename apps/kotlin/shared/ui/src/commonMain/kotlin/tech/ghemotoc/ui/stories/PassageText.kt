/*
 * A few lines quoted from a story or a poem (S1-E16-18a). A poem keeps its own lines and the empty
 * lines between stanzas, and a line that is too long goes on under itself, set in (S1-E5-20).
 * Who calls it: the passage on Home without an account; every other quote in the apps follows.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextIndent
import androidx.compose.ui.unit.em
import tech.ghemotoc.ui.theme.GhemotocText

/** How far the rest of a long line of a poem is set in. */
private val SetIn = 1.5.em

/** True when the words were set in lines by their writer; a paragraph of prose is one line. */
fun hasOwnLines(passage: String): Boolean = '\n' in passage.trim()

/** The passage, in [color]. */
@Composable
fun PassageText(passage: String, color: Color, modifier: Modifier = Modifier) {
    val style = GhemotocText.passage
    val shown = if (hasOwnLines(passage)) style.copy(textIndent = TextIndent(restLine = SetIn)) else style
    Text(passage.trim(), modifier, style = shown, color = color)
}
