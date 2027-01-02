/*
 * Tells Swift when the open pages have to go, because the member they belong to has left (S1-E16-92).
 * Who calls it: RootTabView.swift and RouteStack.swift, as PagesOwnerBridgeKt.<name>.
 * What it calls next: PagesOwner.
 *
 * iOS saves the open pages of every tab and brings them back later, also for a tab that wasn't shown since.
 * So each saved list carries a stamp, and a list with an older stamp belongs to somebody else.
 */
package tech.ghemotoc.ui.navigation

import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch
import tech.ghemotoc.ui.data.backendForScreens
import tech.ghemotoc.ui.platform.DefaultsNotes
import tech.ghemotoc.ui.platform.PagesOwner

/** The note with the stamp. */
private const val STAMP_NOTE = "pages-stamp"

/** The stamp of the pages that may be open now: how many times a member has left this phone. */
fun pagesStamp(): String = DefaultsNotes.read(STAMP_NOTE) ?: "0"

/**
 * Follows the owner of the pages for the app's life.
 *
 * @param onLeft hears the new stamp each time every page has to close.
 */
fun watchPagesOwner(onLeft: (String) -> Unit) {
    val owner = PagesOwner(backendForScreens.session, DefaultsNotes)
    MainScope().launch {
        owner.leaves.collect {
            DefaultsNotes.write(STAMP_NOTE, ((pagesStamp().toIntOrNull() ?: 0) + 1).toString())
            onLeft(pagesStamp())
        }
    }
}
