/*
 * What the Library tab shows (APPS-LIB-1; boards C01, C08, X17 and X18).
 * Who calls it: LibraryRepository builds it, LibraryScreen draws it.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.library

/** The Library for one reader. */
sealed interface LibraryContent {
    /** Nobody is signed in: what a library is for, and the ways in. */
    data object SignedOut : LibraryContent

    /**
     * A signed-in member's Library.
     *
     * @property followed how many writers, stories, genres and tags they follow.
     * @property readingDays null while they keep reading days off.
     * @property readingGoal not shown while the team has it off, or when it couldn't be read.
     */
    data class Member(
        val overview: LibraryAnswer,
        val shelves: List<ShelfAnswer>,
        val followed: Int,
        val readingDays: ReadingHabitAnswer?,
        val readingGoal: ReadingGoalAnswer = ReadingGoalAnswer(),
    ) : LibraryContent
}
