/*
 * Text in the middle of a page, a card or a window (S1-E16-18d).
 * Who calls it: StartMessage and the parts of a screen that stand in the middle.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.style.TextAlign

/** The same style, centered, with lines of about the same length, so no line holds one word alone. */
internal fun TextStyle.centered(): TextStyle = copy(textAlign = TextAlign.Center, lineBreak = LineBreak.Heading)
