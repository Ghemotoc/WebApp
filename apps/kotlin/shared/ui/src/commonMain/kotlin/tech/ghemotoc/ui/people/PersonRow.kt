/*
 * A person as a row: their circle, their name, a line of facts and at most one button
 * (S1-E16-17a; Sasha's part PersonRow).
 * Who calls it: Search, Following and Blocked accounts.
 * What it calls next: ListRow, PersonCircle, and whatever the screen passes as onOpen.
 */
package tech.ghemotoc.ui.people

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.profile.PersonCircle
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The row.
 *
 * @param name the pen name, or "@username" for a person without one.
 * @param handle the username, which the circle's color goes by.
 * @param line the facts under the name, or null.
 * @param onOpen opens the person's page, or null for a row that opens nothing.
 * @param isNew puts a bold "New" before the line.
 * @param linesUnder how many lines the facts may take.
 * @param button the one thing to do here, such as Unblock.
 */
@Composable
internal fun PersonRow(
    name: String,
    handle: String,
    line: String?,
    onOpen: (() -> Unit)?,
    end: RowEnd? = null,
    isNew: Boolean = false,
    linesUnder: Int = Int.MAX_VALUE,
    button: @Composable () -> Unit = {},
) = ListRow(
    name,
    line,
    titleLook(linesUnder = linesUnder),
    onOpen,
    end = end,
    isNew = isNew,
    before = { CircleInRow(name, handle) },
    after = button,
)

/** The circle; a quiet one while its color is on its way, so it never changes color in front of you. */
@Composable
private fun CircleInRow(name: String, handle: String) {
    val colour = circleColourOf(handle)
    if (colour == null) {
        Box(Modifier.size(GhemotocSize.portraitRow).background(GhemotocTokens.colors.panel, CircleShape))
    } else {
        PersonCircle(name.removePrefix("@"), handle, colour, GhemotocSize.portraitRow)
    }
}
