/*
 * What opens when someone presses a notification of the phone (S1-E16-42).
 * Who calls it: each frame, with the kind and the ID the message carries; it holds nothing else.
 * What it calls next: the member's own notifications, then the same page the Inbox opens for that
 * note, so a chapter's questions about age and hard themes come up as always.
 */
package tech.ghemotoc.ui.notifying

import kotlinx.coroutines.flow.first
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.inbox.InboxRepository
import tech.ghemotoc.ui.inbox.noteText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.routeForSitePath

/**
 * The screen for a pressed notification, which counts as read from then on.
 *
 * @param noteId the ID in the message; for a message about several notes, the first of them.
 * @param isSeveral the message said there is more than one; the Inbox lists them.
 * @param language the app's language, for links that depend on it.
 * @return the Inbox when the note can't be found, or null when nobody is signed in any more.
 */
suspend fun routeForNotification(backend: GhemotocBackend, noteId: String, isSeveral: Boolean, language: String): AppRoute? {
    // Step 1: an app that was closed first finds out who is signed in.
    val signIn = backend.session.signInState.first { it != SignInState.Checking }
    if (signIn == SignInState.SignedOut) return null
    if (isSeveral) return AppRoute.Inbox

    // Step 2: the message says no more than an ID, so the page comes from the member's own list.
    val inbox = InboxRepository(backend.calls)
    val notes = (inbox.notes() as? DataResult.Success)?.value?.notifications.orEmpty()
    val note = notes.find { it.id == noteId } ?: return AppRoute.Inbox
    val route = noteText(note, language)?.address?.let(::routeForSitePath) ?: return AppRoute.Inbox

    // Step 3: opened means read, as in the Inbox. If that fails, the note only stays new.
    inbox.markNotesRead(listOf(note.id))
    return route
}
