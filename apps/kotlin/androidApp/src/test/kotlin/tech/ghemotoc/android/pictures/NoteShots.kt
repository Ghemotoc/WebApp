/*
 * The pictures of the notes on paragraphs and of choosing the words they are on (S1-E16-36).
 * Who calls it: ScreenPicturesTest, with the answers of reader-pages.json and teacher.json, written by hand.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute

private const val THREE_NOTES = "3 comments on this paragraph, the writer answered"
private const val LARGE = 2f

/** The numbers beside the text, the window, a pressed sentence, and a pause. */
internal fun noteShots(): List<Shot> {
    val chapter = Shot("notes-numbers", route = AppRoute.Chapter("notes", "rdr1"))
    val window = chapter.copy(name = "notes", taps = listOf(THREE_NOTES))
    val choosing = window.copy(name = "notes-choose", taps = window.taps + "Choose sentences")
    return listOf(
        chapter,
        chapter.copy(name = "notes-numbers-night", device = Device.PhoneNight),
        chapter.copy(name = "notes-numbers-large", textSize = LARGE),
        chapter.copy(name = "notes-numbers-tablet", device = Device.Tablet),
        window,
        window.copy(name = "notes-tablet", device = Device.Tablet),
        choosing,
        choosing.copy(name = "notes-chosen", taps = choosing.taps + listOf("Tonight she counted forty-one.", "Done")),
        chapter.copy(name = "notes-paused", route = AppRoute.Chapter("last", "rdr1"), taps = listOf("12 comments on this paragraph")),
        // This paragraph has no notes, so only a long press on its words opens the window.
        chapter.copy(name = "notes-pressed", heldOn = "pencil"),
        chapter.copy(name = "notes-pressed-ro-large", heldOn = "singing", language = "ro", textSize = LARGE),
    )
}

/** A poem's note, and its lines to choose from. */
internal fun poemNoteShots(): List<Shot> {
    val note = Shot("notes-poem", route = AppRoute.Chapter("sample-7", "smp00701"), taps = listOf("1 comment on this paragraph"))
    return listOf(
        note,
        note.copy(name = "notes-poem-choose", taps = note.taps + listOf("Choose lines", "The rain is not.")),
    )
}
