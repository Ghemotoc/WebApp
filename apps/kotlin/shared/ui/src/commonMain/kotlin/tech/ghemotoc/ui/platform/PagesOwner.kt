/*
 * Whose pages are open on this phone (S1-E16-92). When a member logs out, or another one logs in, the next
 * person finds nothing of the last one: no open page, no typed text and no search.
 * Who calls it: PhoneFrame on Android, and PagesOwnerBridge for RootTabView.swift on Apple's devices.
 * What it calls next: SessionRepository.accountHere and DeviceNotes.
 *
 * Drafts that are not sent stay on the phone for their writer: each says whose it is (KeptDrafts,
 * KeptMessages, ThreadDrafts).
 */
package tech.ghemotoc.ui.platform

import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import tech.ghemotoc.data.AccountHere
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.ui.search.RecentSearches

/** The note that remembers whose pages are open, also after the app was closed. */
private const val OWNER_NOTE = "pages-owner"

/**
 * Remembers the owner of the open pages and says when they have to go.
 *
 * @param session who is logged in.
 * @param notes where the owner is kept on this phone; it never leaves it.
 */
class PagesOwner(private val session: SessionRepository, private val notes: DeviceNotes) {
    /**
     * One signal each time the pages have to go. A visitor who logs in keeps the page, because it is
     * their own, and so does a member who loses the connection.
     */
    val leaves: Flow<Unit> = flow {
        session.accountHere.collect { now ->
            if (isSomeoneElse(now)) {
                RecentSearches.forget(notes)
                emit(Unit)
                // The note goes last: if the phone stops the app halfway, the next start closes the pages.
                notes.write(OWNER_NOTE, null)
            }
            if (now is AccountHere.Member) notes.write(OWNER_NOTE, now.key)
        }
    }

    /** True when the pages belong to a member who isn't here any more. */
    private fun isSomeoneElse(now: AccountHere): Boolean {
        val owner = notes.read(OWNER_NOTE) ?: return false
        return when (now) {
            AccountHere.Unknown -> false
            AccountHere.Nobody -> true
            is AccountHere.Member -> now.key != owner
        }
    }
}
