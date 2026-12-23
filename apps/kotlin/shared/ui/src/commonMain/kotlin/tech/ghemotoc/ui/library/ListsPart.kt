/*
 * The lists that fill by themselves, and what the member follows (APPS-LIB-1; board X17).
 * Who calls it: LibraryScreen.
 * What it calls next: the LibraryList and Following routes.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.RowScope
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.vector.ImageVector
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__listsNote
import tech.ghemotoc.ui.resources.library__tabs__following
import tech.ghemotoc.ui.stories.ForwardArrow
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The rows, and a line on how the lists fill. */
@Composable
internal fun ListsPart(counts: ListCountsAnswer, followed: Int, open: (AppRoute) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        RowsBox {
            OwnList.entries.forEach { list ->
                BoxRow(iconOf(list), stringResource(list.title), onClick = { open(AppRoute.LibraryList(list.key)) }) {
                    CountAndArrow(list.countIn(counts))
                }
                RowLine()
            }
            val following = stringResource(Res.string.library__tabs__following)
            BoxRow(GhemotocIcons.People, following, onClick = { open(AppRoute.Following) }) {
                CountAndArrow(followed)
            }
        }
        MetaText(stringResource(Res.string.appLibrary__listsNote))
    }
}

/** How many, and the arrow that says the row opens. */
@Composable
private fun RowScope.CountAndArrow(count: Int) {
    MetaText(count.toString())
    ForwardArrow()
}

/** Each list's icon; decoration beside its name. */
private fun iconOf(list: OwnList): ImageVector = when (list) {
    OwnList.Reading -> GhemotocIcons.OpenBook
    OwnList.Saved -> GhemotocIcons.Bookmark
    OwnList.Finished -> GhemotocIcons.Check
}
