/*
 * Makes a quote card the way the reader's window does (S1-E16-39; board X14): the card in its colors,
 * the picture that goes to another app, and the limit of one card a chapter.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: QuoteCardWindow over prepared answers.
 */
package tech.ghemotoc.android.pictures

import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.net.Uri
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.Modifier
import androidx.core.content.IntentCompat
import java.io.File
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.ui.quotes.QuoteCardWindow
import tech.ghemotoc.ui.quotes.QuotedChapter
import tech.ghemotoc.ui.theme.GhemotocTheme

private const val ALREADY_ASKED = "quote_card_state"
private const val MAKE = "make_quote_card"

/** How long the phone gets to make one picture, in tries of PAUSE milliseconds. */
private const val LONGEST = 100
private const val PAUSE = 50L

private val quoted = QuotedChapter(
    storySlug = "salt",
    chapterCode = "c-15",
    storyTitle = "The Salt Mine Choir",
    languageCode = "en",
    writer = "inkwolf",
    link = "https://example.org/s/salt/c-15",
    passage = "Nobody told Ilinca that salt could sing. She learned it the first night, when the lift doors closed behind her.",
)

private val poem = quoted.copy(passage = "The salt keeps what the choir forgets,\nthe lift goes up,\n\nthe dark stays down.")

/** The window in its looks, then a whole card from the first press to the limit. */
internal fun walkThroughAQuoteCard() {
    val phone = "en-${Device.Phone.qualifiers}"
    savedAs("quote-card") { openCard(phone, quoted) }
    savedAs("quote-card-night-poem") { openCard("en-${Device.PhoneNight.qualifiers}", poem) }
    savedAs("quote-card-too-long") { openCard(phone, quoted.copy(passage = quoted.passage.repeat(3))) }
    savedAs("quote-card-limit") { openCard(phone, quoted, freshDatabase(isAlreadyMade = true)) }
    savedAs("quote-card-tablet") { openCard("en-${Device.Tablet.qualifiers}", quoted) }
    RuntimeEnvironment.setFontScale(2f)
    savedAs("quote-card-large") { openCard("de-${Device.SmallPhone.qualifiers}", quoted) }
    RuntimeEnvironment.setFontScale(1f)
    aCardIsSharedAndCountedOnce()
    aRefusalSaysWhy()
}

/** Pictures one window and closes it, before the next one opens. */
private fun savedAs(name: String, open: () -> ActivityController<ComponentActivity>) {
    val app = open()
    OpenApp(app).savePicture(name)
    app.close()
}

private fun ActivityController<ComponentActivity>.close() {
    pause().stop().destroy()
    letItSettle()
}

private fun freshDatabase(isAlreadyMade: Boolean = false, outcome: String = "ok") = FakeHomeDatabase(
    mutableMapOf(
        ALREADY_ASKED to """{"allowed":true,"already_made":$isAlreadyMade}""",
        MAKE to """{"outcome":"$outcome"}""",
    ),
)

/** Opens the window over an empty page. */
private fun openCard(look: String, card: QuotedChapter, database: FakeHomeDatabase = freshDatabase()): ActivityController<ComponentActivity> {
    RuntimeEnvironment.setQualifiers(look)
    return Robolectric.buildActivity(ComponentActivity::class.java).setup().also { app ->
        app.get().setContent {
            GhemotocTheme { Box(Modifier.fillMaxSize()) { QuoteCardWindow(card, database, onClose = { }) } }
        }
        letItSettle()
    }
}

/** Share hands over the picture; a second Share of the same card isn't counted again. */
private fun aCardIsSharedAndCountedOnce() {
    val database = freshDatabase()
    val app = openCard("en-${Device.Phone.qualifiers}", quoted, database)
    forgetWhatWasOpened(app.get())
    val page = OpenApp(app)
    page.measureParts()
    page.tapOn("Sky")
    repeat(2) {
        page.tapOn("Share")
        val menu = checkNotNull(startedBy(app.get())) { "Share opened nothing" }
        val send = checkNotNull(IntentCompat.getParcelableExtra(menu, Intent.EXTRA_INTENT, Intent::class.java))
        assertEquals("image/jpeg", send.type)
        assertTrue(send.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0, "The other app may not read the picture")
        val address = checkNotNull(IntentCompat.getParcelableExtra(send, Intent.EXTRA_STREAM, Uri::class.java))
        val bytes = checkNotNull(app.get().contentResolver.openInputStream(address)).use { it.readBytes() }
        File("build/screen-pictures/quote-card-shared.jpg").writeBytes(bytes)
        val picture = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        // The corner has the picked color, the sky (red 223), not the pink before it (red 255); a JPEG is a step off.
        assertTrue(Color.red(picture.getPixel(2, 2)) in 220..226, "The picture isn't in the picked color")
    }
    assertEquals(1, database.asked.count { it == MAKE }, "The card was counted more than once")

    // The shared cards are still on the phone's list: a slow save would read them as its own window.
    forgetWhatWasOpened(app.get())
    page.tapOn("Save image")
    var saving: Intent? = null
    var triesLeft = LONGEST
    while (saving == null && triesLeft-- > 0) {
        Thread.sleep(PAUSE)
        letItSettle()
        saving = shadowOf(app.get()).nextStartedActivityForResult?.intent
    }
    assertEquals(Intent.ACTION_CREATE_DOCUMENT to "quote-card.jpg", saving?.action to saving?.getStringExtra(Intent.EXTRA_TITLE))
    app.close()
}

/** The writer switched cards off while the window was open. */
private fun aRefusalSaysWhy() {
    val app = openCard("en-${Device.Phone.qualifiers}", quoted, freshDatabase(outcome = "switched_off"))
    forgetWhatWasOpened(app.get())
    val page = OpenApp(app)
    page.measureParts()
    page.tapOn("Share")
    page.savePicture("quote-card-switched-off")
    assertEquals(null, shadowOf(app.get()).nextStartedActivity, "A card the writer refused was still shared")
    app.close()
}

/**
 * The phone's two lists of what was opened also hold the windows of an earlier walk or press. Each window
 * stands on both, and taking it from one leaves it on the other.
 */
private fun forgetWhatWasOpened(screen: ComponentActivity) {
    while (shadowOf(screen).nextStartedActivity != null) Unit
    while (shadowOf(screen).nextStartedActivityForResult != null) Unit
}

/** What the screen opened, once the picture is made. */
private fun startedBy(screen: ComponentActivity): Intent? {
    var triesLeft = LONGEST
    while (triesLeft-- > 0) {
        letItSettle()
        shadowOf(screen).nextStartedActivity?.let { return it }
        Thread.sleep(PAUSE)
    }
    return null
}
