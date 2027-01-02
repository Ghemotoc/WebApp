/*
 * Turns words and what stands around them to the side their alphabet starts at (S1-E16-62; the
 * website's S1-E18-45).
 * Who calls it: a chapter and a blurb, which know their language; posts, comments, messages and
 * text fields, where the letters decide.
 * What it calls next: nothing. TextStyle.inLanguage() does the same for one text of a story.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.LayoutDirection

/**
 * The style for words a member wrote, whose language nobody told us: the first letter decides the
 * side. The text needs the whole width, or it can't reach the right side.
 */
internal fun TextStyle.byItsLetters(): TextStyle = copy(textDirection = TextDirection.ContentOrLtr)

/**
 * Puts bullets, indents and margins on the side where the words start.
 *
 * @param isRightToLeft whether the words in [content] run from right to left; otherwise nothing changes.
 */
@Composable
internal fun RunningWith(isRightToLeft: Boolean, content: @Composable () -> Unit) {
    val direction = if (isRightToLeft) LayoutDirection.Rtl else LocalLayoutDirection.current
    CompositionLocalProvider(LocalLayoutDirection provides direction, content = content)
}
