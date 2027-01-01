/*
 * What the chapter editor shows about its text and its last save (S1-E16-13; the website's
 * SaveState in useAutosave.ts).
 * Who calls it: ChapterSaver makes it; the editor's screen draws it.
 * What it calls next: nothing.
 */
package tech.ghemotoc.data

/** The longest title and text the database takes (TITLES-1; chapter_max_characters). */
const val LONGEST_CHAPTER_TITLE: Int = 200
const val LONGEST_CHAPTER: Int = 100_000

/** Why a text can't be saved as it is. */
enum class TextProblem { TitleTooLong, TextTooLong, Refused }

/** Where the choice between two texts of a chapter stands. */
enum class VersionChoice {
    /** Nothing picked yet. */
    Open,

    /** Picked; the other text is on its way to History. */
    Keeping,

    /** The other text couldn't be put in History, so nothing changed and both are still here. */
    Failed,
}

/** Where the text is safe. */
sealed interface SaveState {
    /** Whether saving stopped until the writer does something. */
    val needsWriter: Boolean
        get() = this is Conflict || this is Invalid || this == NotActive || this == Gone

    /** Nothing typed since it opened. */
    data object Idle : SaveState

    /** Typed a moment ago. */
    data object Unsaved : SaveState

    /** On its way. */
    data object Saving : SaveState

    /** In the account. */
    data object Saved : SaveState

    /** On this phone only, until there is a connection. */
    data object OnDevice : SaveState

    /** The server failed; it is tried again, and the text is on this phone. */
    data object Retrying : SaveState

    /**
     * Another device saved a newer text.
     *
     * @property other that text, or null until it is read.
     * @property choice what became of the writer's pick.
     */
    data class Conflict(val other: SavedChapter?, val choice: VersionChoice = VersionChoice.Open) : SaveState

    /** This account can't write now. */
    data object NotActive : SaveState

    /** The chapter was deleted. */
    data object Gone : SaveState

    /** The text breaks a rule. */
    data class Invalid(val why: TextProblem) : SaveState
}

/** The editor's page. */
sealed interface ChapterSheet {
    /** Being read. */
    data object Loading : ChapterSheet

    /** Couldn't be opened, and this phone has no text of it either. */
    data class Problem(val problem: DataProblem) : ChapterSheet

    /**
     * Ready to write in.
     *
     * @property words the newest text, typed or loaded.
     * @property edition goes up each time the words come from somewhere else than the keyboard (the
     *   writer picked the other device's text); the text field then starts again from [words].
     * @property broughtBack when the version was kept that came back from History, as the database
     *   sends it; null again once the writer types.
     */
    data class Open(
        val place: ChapterPlace,
        val words: ChapterWords,
        val save: SaveState = SaveState.Idle,
        val edition: Int = 0,
        val broughtBack: String? = null,
    ) : ChapterSheet
}

/** What stops [words] from being saved, or null. The database checks the same and more. */
internal fun textProblemIn(words: ChapterWords): TextProblem? = when {
    words.title.length > LONGEST_CHAPTER_TITLE -> TextProblem.TitleTooLong
    words.body.length > LONGEST_CHAPTER -> TextProblem.TextTooLong
    else -> null
}
