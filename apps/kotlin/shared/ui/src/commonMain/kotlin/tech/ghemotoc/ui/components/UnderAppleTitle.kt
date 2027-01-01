/*
 * The first line of a page reaches into the title's row (S1-E16-68; rule 25 of the quiet frame, Sasha,
 * 1 Jan 2027). With an iPad's tabs at the top Apple gives the title a row of its own, which is much
 * higher than its letters, so a line under that row would stand too far away.
 * Who calls it: PageList, StartPage, StoryGrid and the lists of stories for the page; LineUnderBar, a
 * shelf's facts and the count of a list for the line.
 * What it calls next: nothing.
 *
 * It takes two parts, because a list cuts off what stands above its top: the list itself begins
 * higher, and only its first line moves up there. Everywhere else both do nothing.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.navigation.LocalAppleBar
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSpace

/** True while Apple shows this page's title in a row under an iPad's tabs. */
@Composable
internal fun hasAppleTitleRow(): Boolean =
    LocalSideMenu.current == SideMenu.TabsOnTop && LocalAppleBar.current?.title != null

/** The room a page that begins higher keeps free over its content, so only its first line moves. */
@Composable
internal fun roomUnderAppleTitle(): Dp = if (hasAppleTitleRow()) GhemotocFixed.countIntoAppleTitle else GhemotocSpace.none

/** Lets a list begin higher by [room], from [roomUnderAppleTitle]. Its foot stays where it was. */
internal fun Modifier.beginsHigher(room: Dp): Modifier = layout { page, limits ->
    val up = room.roundToPx()
    val highest = if (limits.hasBoundedHeight) limits.maxHeight + up else limits.maxHeight
    val placed = page.measure(limits.copy(minHeight = limits.minHeight + up, maxHeight = highest))
    layout(placed.width, placed.height - up) { placed.place(0, -up) }
}

/** Moves the first line up by [into], and what follows it with it. */
private fun Modifier.movedUp(into: Dp): Modifier = layout { line, limits ->
    val placed = line.measure(limits)
    val up = into.roundToPx()
    layout(placed.width, (placed.height - up).coerceAtLeast(0)) { placed.place(0, -up) }
}

/** For a sentence or a line of facts that keeps 16 over itself. */
@Composable
fun Modifier.sentenceUnderAppleTitle(): Modifier =
    if (hasAppleTitleRow()) movedUp(GhemotocFixed.sentenceIntoAppleTitle) else this

/** For a count in a row as high as a button, with [above] over that row. */
@Composable
internal fun Modifier.countUnderAppleTitle(above: Dp): Modifier =
    if (hasAppleTitleRow()) movedUp(GhemotocFixed.countIntoAppleTitle + above) else this
