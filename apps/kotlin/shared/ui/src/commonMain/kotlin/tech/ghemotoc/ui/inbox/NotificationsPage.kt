/*
 * The notifications under the Inbox's first tab (S1-E16-23; board E11).
 * Who calls it: InboxScreen.
 * What it calls next: noteText() for the words, and the page a note is about: a screen of the app,
 * or the website for a page the app doesn't have yet.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalUriHandler
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.routeForSitePath
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__noNotifications
import tech.ghemotoc.ui.resources.notifications__page__title
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.story.interfaceLanguage

/** The list. @param state what the loader has. */
@Composable
internal fun NotificationsPage(state: ScreenState<NotesPage>, notes: NotesLoader) {
    val title = stringResource(Res.string.notifications__page__title)
    val language = interfaceLanguage()
    ListPageState(state, title, notes.loader::tryAgain, { RowsSkeleton() }) { page ->
        // A kind this version of the app doesn't know has no words, so it isn't shown.
        val rows = remember(page.notes, language) { page.notes.mapNotNull { note -> noteText(note, language)?.let { note to it } } }
        if (rows.isEmpty() && !page.hasOlder) {
            StartPage { StartMessage(stringResource(Res.string.appInbox__noNotifications)) }
        } else {
            NoteList(rows, page, notes)
        }
    }
}

/** The rows and, at their end, the next page. */
@Composable
private fun NoteList(rows: List<Pair<NoteAnswer, NoteText>>, page: NotesPage, notes: NotesLoader) {
    val open = openSitePage()
    PageList {
        pageRows(rows, key = { (note, _) -> note.id }) { (note, words) ->
            NoteRow(note, words, onOpen = {
                notes.opened(note)
                words.address?.let(open)
            })
        }
        if (page.hasOlder) {
            item(key = "older") { PageSection { MoreFoot(page.notes.size, page.hasOlderFailed, notes::loadOlder) } }
        }
    }
}

/** One note; the whole row is one button. A sentence is never cut: some say what to do by when. */
@Composable
private fun NoteRow(note: NoteAnswer, words: NoteText, onOpen: () -> Unit) = ListRow(
    words.title.read(),
    words.line?.read(),
    titleLook(titleLines = Int.MAX_VALUE),
    onOpen,
    end = timeAtEnd(note.at),
    isNew = !note.isRead,
)

/** Opens a page of the website by its address: in the app when it has that page. */
@Composable
internal fun openSitePage(): (String) -> Unit {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    return { path ->
        val route = routeForSitePath(path)
        if (route != null) navigator.open(route) else browser.openUri(GhemotocBrand.siteUrl + path)
    }
}
