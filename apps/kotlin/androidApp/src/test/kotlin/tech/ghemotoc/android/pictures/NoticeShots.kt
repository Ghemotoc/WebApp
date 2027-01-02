/*
 * Pictures of the notice staff put over every page (S1-E16-101).
 * Who calls it: ScreenPicturesTest.
 * What it calls next: nothing.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute

/** The largest text size of a phone. */
private const val LARGEST_TEXT = 2f

/** One live notice of a kind, as website_content() answers. */
internal fun liveNotice(kind: String, text: String): Map<String, String> = mapOf(
    SampleDatabase.NOTICES to """[{"market_code":"ro","entry_key":"repairs","language_code":"en","show_from":"2027-01-02T00:00:00Z",
        "content":{"texts":{"en":"$text"},"link":"/help","noticeType":"$kind","showOn":"all","audience":"everyone"}}]""",
)

internal const val REPAIRS_NOTICE = "Comments are off while we repair something. They come back today at 18:00."

/** The strip over Home, a deeper page and the reader, by day, at night, at the largest text and on a tablet. */
internal fun noticeShots(): List<Shot> {
    val home = Shot("notice-home")
    return listOf(
        home,
        home.copy(name = "notice-home-night", device = Device.PhoneNight),
        home.copy(name = "notice-home-large", textSize = LARGEST_TEXT),
        home.copy(name = "notice-home-tablet", device = Device.Tablet),
        home.copy(name = "notice-closed", taps = listOf("Close this notice")),
        Shot("notice-story", route = AppRoute.Story("sample-1")),
        Shot("notice-reader", route = AppRoute.Chapter("sample-1", "smp00101")),
        Shot("notice-log-in", route = AppRoute.LogIn),
    )
}
