/*
 * Where a group of buttons stands, which decides its width and its edge (S1-E16-54, S1-E16-80).
 * Who provides it: StartMessage under its words, EmptyPage at its foot.
 * Who calls it: ButtonGroup, ButtonBody, QuietButton and SmallLine.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.staticCompositionLocalOf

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
}

/** The place around this part. */
internal val LocalButtonPlace = staticCompositionLocalOf { ButtonPlace.Anywhere }
