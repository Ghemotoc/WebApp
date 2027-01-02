/*
 * Where a group of buttons stands, which decides its width and its edge (S1-E16-54, S1-E16-80, S1-E16-81).
 * Who provides it: StartMessage under its words, EmptyPage at its foot, FormPage and WindowPage for all they hold.
 * Who calls it: ButtonGroup, ButtonBody, QuietButton, and the small lines and links beside them.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.runtime.Composable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.Dp

/** The places. @property startsLeft true where the buttons share the left edge of the words, or the right one in Arabic. */
internal enum class ButtonPlace(val startsLeft: Boolean) {
    /** In the middle of a page, a card or a window. */
    Anywhere(startsLeft = false),

    /** Under the words of a page that failed or isn't here. */
    UnderWholePage(startsLeft = true),

    /** Under the words of an empty list: one under the other, with one width. */
    UnderEmptyList(startsLeft = true),

    /** At the foot of an EmptyPage: as wide as its words on a phone. */
    PageFoot(startsLeft = true),

    /** In a short form or a small window: one under the other, as wide as the fields and the words. */
    InColumn(startsLeft = true),
}

/** The place around this part. */
internal val LocalButtonPlace = staticCompositionLocalOf { ButtonPlace.Anywhere }

/** True where small lines and links start at the left, as the words and buttons around them do. */
@Composable
internal fun startsLeft(): Boolean = LocalButtonPlace.current.startsLeft

/** This style at the left or in the middle, as the words around it stand. */
@Composable
internal fun TextStyle.asAround(): TextStyle = if (startsLeft()) this else centered()

/** Parts on one line, from the left or in the middle, as the words around them stand. */
@Composable
internal fun lineFrom(gap: Dp): Arrangement.Horizontal = Arrangement.spacedBy(gap, if (startsLeft()) Alignment.Start else Alignment.CenterHorizontally)
