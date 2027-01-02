/*
 * The pictures of the card that says what a selected word means (S1-E4-18b; boards B12 to B12e).
 * Who calls it: ScreenPicturesTest, with the answers of reader-pages.json and the words of SampleWords.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute

private const val LARGE = 2f

/** The card in each of its states and on each size. Romanian and two words keep the bar: see noteShots(). */
internal fun wordShots(): List<Shot> {
    val found = Shot("word", route = AppRoute.Chapter("ends", "rdr1"), heldOn = "stone")
    return listOf(
        found,
        found.copy(name = "word-night", device = Device.PhoneNight),
        found.copy(name = "word-large", device = Device.SmallPhone, textSize = LARGE, heldOn = "closed"),
        // A classic that may be shared has all four buttons.
        found.copy(name = "word-four-buttons-large", route = AppRoute.Chapter("classic", "rdr1"), device = Device.SmallPhone, textSize = LARGE, heldOn = "evening"),
        found.copy(name = "word-tablet", device = Device.Tablet),
        found.copy(name = "word-two-kinds", heldOn = "faded"),
        found.copy(name = "word-unknown", heldOn = "Petru"),
        found.copy(name = "word-looking", heldOn = "lamps"),
        found.copy(name = "word-no-answer", heldOn = "hymnbook"),
        // Two words: the bar, without a word about a dictionary.
        found.copy(name = "word-two-words", heldUntil = "keeps"),
        // A screen reader's way to the same meaning (S1-E16-91).
        found.copy(name = "word-list", heldOn = null, spoken = "stone" to "Look up a word"),
        found.copy(name = "word-from-list", heldOn = null, spoken = "stone" to "Look up a word", tapsOnWords = listOf("stone")),
        // The cross ends the selection and the chapter is as before.
        found.copy(name = "word-closed", tapsOnWords = listOf("Close")),
    )
}
