/*
 * The pictures of the notes on paragraphs and of choosing the words they are on (S1-E16-36).
 * Who calls it: ScreenPicturesTest, with the answers of reader-pages.json and teacher.json, written by hand.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute

private const val THREE_NOTES = "3 comments on this paragraph, the writer answered"
private const val COMMENTS = "8 comments"
private const val LARGE = 2f

/** The numbers beside the text, the window, a pressed sentence, and a pause. */
internal fun noteShots(): List<Shot> {
    val chapter = Shot("notes-numbers", route = AppRoute.Chapter("notes", "rdr1"))
    val window = chapter.copy(name = "notes", taps = listOf(THREE_NOTES))
    val pressed = chapter.copy(name = "notes-pressed", heldOn = "pencil")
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
        // The bar on one word, on several, at night, and in a language with longer words.
        pressed,
        pressed.copy(name = "notes-pressed-more", heldUntil = "verse"),
        pressed.copy(name = "notes-pressed-night", device = Device.PhoneNight),
        pressed.copy(name = "notes-pressed-ro-large", heldOn = "singing", language = "ro", textSize = LARGE),
        // The first line has no room above it, so the bar stands under it.
        pressed.copy(name = "notes-pressed-top", heldOn = "lamps", heldUntil = "nine"),
        // A classic may be copied too.
        chapter.copy(name = "notes-pressed-classic", route = AppRoute.Chapter("classic", "rdr1"), heldOn = "garret", heldUntil = "lodged"),
        pressed.copy(name = "notes-from-words", tapsOnWords = listOf("Note")),
        // Quote opens the card with the words; Sky is one of its colors, so the tap says that it is open (S1-E16-39).
        pressed.copy(name = "notes-quote-card", heldUntil = "verse", tapsOnWords = listOf("Quote", "Sky")),
        pressed.copy(name = "notes-from-words-tablet", device = Device.Tablet, heldOn = "forty voices", tapsOnWords = listOf("Note")),
        // Over 1000 wide, comments stand beside the chapter too.
        chapter.copy(name = "comments-beside-tablet", route = AppRoute.Chapter("ends", "rdr1"), isAtFoot = true, device = Device.Tablet, taps = listOf(COMMENTS)),
        chapter.copy(name = "comments-beside-tablet-night", route = AppRoute.Chapter("ends", "rdr1"), isAtFoot = true, device = Device.TabletNight, taps = listOf(COMMENTS)),
    )
}

/** A poem's note, and its lines to choose from. */
internal fun poemNoteShots(): List<Shot> {
    val note = Shot("notes-poem", route = AppRoute.Chapter("sample-7", "smp00701"), taps = listOf("1 comment on this paragraph"))
    return listOf(
        note,
        Shot("notes-poem-pressed", route = note.route, heldOn = "rain"),
        note.copy(name = "notes-poem-choose", taps = note.taps + listOf("Choose lines", "The rain is not.")),
    )
}
