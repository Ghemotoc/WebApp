/*
 * The lists that fill by themselves, and what the member follows (APPS-LIB-1; board X17).
 * Who calls it: LibraryScreen.
 * What it calls next: the LibraryList and Following routes.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.vector.ImageVector
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__listsNote
import tech.ghemotoc.ui.resources.library__tabs__following
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The rows, and a line on how the lists fill. */
@Composable
internal fun ListsPart(counts: ListCountsAnswer, followed: Int, open: (AppRoute) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        Column {
            OwnList.entries.forEach { list ->
                SettingRow(
                    stringResource(list.title),
                    onOpen = { open(AppRoute.LibraryList(list.key)) },
                    value = list.countIn(counts).toString(),
                    icon = iconOf(list),
                )
            }
            SettingRow(
                stringResource(Res.string.library__tabs__following),
                onOpen = { open(AppRoute.Following) },
                value = followed.toString(),
                icon = GhemotocIcons.People,
            )
        }
        MetaText(stringResource(Res.string.appLibrary__listsNote))
    }
}

/** Each list's icon; decoration beside its name. */
private fun iconOf(list: OwnList): ImageVector = when (list) {
    OwnList.Reading -> GhemotocIcons.OpenBook
    OwnList.Saved -> GhemotocIcons.Bookmark
    OwnList.Finished -> GhemotocIcons.Check
}
