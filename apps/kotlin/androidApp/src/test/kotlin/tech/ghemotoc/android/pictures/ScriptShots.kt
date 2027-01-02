/*
 * Pictures of a film script, a song and an audio drama in the reader (S1-E16-90).
 * Who calls it: ScreenPicturesTest, with the answers of reader-pages.json, written by hand.
 * What it calls next: nothing.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute

/** The largest text a phone offers. */
private const val LARGEST = 2f

/** Each layout on a phone, by night, at the largest text on a small phone, and on a tablet. */
internal fun scriptShots(): List<Shot> {
    val layouts = listOf("film", "song", "audio").flatMap { layout ->
        val day = Shot("reader-$layout", route = AppRoute.Chapter(layout, "rdr1"))
        listOf(
            day,
            day.copy(name = "reader-$layout-night", device = Device.PhoneNight),
            day.copy(name = "reader-$layout-large", device = Device.SmallPhone, textSize = LARGEST),
            day.copy(name = "reader-$layout-tablet", device = Device.UprightTablet),
        )
    }
    return layouts + Shot("reader-film-hebrew", route = AppRoute.Chapter("film-hebrew", "rdr1"))
}
