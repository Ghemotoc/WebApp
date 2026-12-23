/*
 * Why the database turned down a change to a bookshelf, and the words for it (APPS-LIB-1; the
 * website's readingListFailureKey() in src/features/library/api/readingLists.ts).
 * Who calls it: LibraryRepository gives the reason; New shelf and Edit shelf show the words.
 * What it calls next: the generated texts library.lists.errors.
 */
package tech.ghemotoc.ui.library

import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__tooManyShelves
import tech.ghemotoc.ui.resources.library__lists__errors__nameHtml
import tech.ghemotoc.ui.resources.library__lists__errors__nameLength
import tech.ghemotoc.ui.resources.library__lists__errors__nameTaken
import tech.ghemotoc.ui.resources.library__lists__errors__notActive
import tech.ghemotoc.ui.resources.library__lists__errors__publicNeeds18
import tech.ghemotoc.ui.resources.library__lists__errors__saveFailed
import tech.ghemotoc.ui.resources.library__lists__errors__tooManyStories

/**
 * A reason, with the database's hint for it and the words on screen.
 *
 * @property isAboutName true when the member can fix it in the name field.
 */
enum class ShelfRefusal(val hint: String?, val words: StringResource, val isAboutName: Boolean = false) {
    NameLength("name_length", Res.string.library__lists__errors__nameLength, isAboutName = true),
    NameHtml("name_html", Res.string.library__lists__errors__nameHtml, isAboutName = true),
    NameTaken("name_taken", Res.string.library__lists__errors__nameTaken, isAboutName = true),
    TooManyShelves("too_many_lists", Res.string.appLibrary__tooManyShelves),
    TooManyStories("too_many_stories", Res.string.library__lists__errors__tooManyStories),
    NotActive("not_active", Res.string.library__lists__errors__notActive),

    /** Public is for members of 18 and over (SHELF-18); the choice is hidden from the others. */
    PublicNeeds18("public_needs_18", Res.string.library__lists__errors__publicNeeds18),

    /** No answer, a shelf that is gone, or a reason this version doesn't know. */
    NotSaved(null, Res.string.library__lists__errors__saveFailed),
    ;

    companion object {
        /** The reason behind [hint]; [NotSaved] without one. */
        fun fromHint(hint: String?): ShelfRefusal =
            entries.firstOrNull { it.hint != null && it.hint == hint } ?: NotSaved
    }
}
