/*
 * The last few searches, kept on this phone only (APPS-HUB-5; board A07; the website's
 * recentSearches.ts). They never reach the server (CLAUDE.md rule 12).
 * Who calls it: SearchLoader, and PagesOwner, which forgets them when a member leaves (S1-E16-92).
 * What it calls next: DeviceNotes.
 */
package tech.ghemotoc.ui.search

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.SerializationException
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.ui.platform.DeviceNotes

/** The note's name on the phone. */
private const val NOTE_NAME = "recent-searches"

/** As many as the website keeps. */
private const val MOST_KEPT = 5

private val termList = ListSerializer(String.serializer())

/** The searches, newest first. */
class RecentSearches(private val notes: DeviceNotes) {
    private val current = MutableStateFlow(read())

    /** What the page lists. */
    val terms: StateFlow<List<String>> = current.asStateFlow()

    /** Puts [term] first, once: capitals don't make it another search. */
    fun add(term: String) =
        keep((listOf(term) + current.value.filterNot { it.equals(term, ignoreCase = true) }).take(MOST_KEPT))

    /** Takes one off the list. */
    fun remove(term: String) = keep(current.value - term)

    /** Shows the list and saves it. */
    private fun keep(terms: List<String>) {
        current.value = terms
        notes.write(NOTE_NAME, if (terms.isEmpty()) null else DataJson.encodeToString(termList, terms))
    }

    /** The saved list; a note this version can't read counts as none. */
    private fun read(): List<String> {
        val saved = notes.read(NOTE_NAME) ?: return emptyList()
        return try {
            DataJson.decodeFromString(termList, saved)
        } catch (_: SerializationException) {
            emptyList()
        }
    }

    companion object {
        /** Takes the searches off the phone: they are the last member's, not the next one's. */
        fun forget(notes: DeviceNotes) = notes.write(NOTE_NAME, null)
    }
}
