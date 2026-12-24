/*
 * Tests for the language of the app on an Android phone (S1-E18-15): what MainActivity lays over the
 * phone's settings before a screen is drawn.
 */
package tech.ghemotoc.android.platform

import android.content.Context
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import tech.ghemotoc.ui.platform.appChoicesFor

@RunWith(RobolectricTestRunner::class)
class AppLanguageOnAndroidTest {
    private val context: Context = RuntimeEnvironment.getApplication()

    /** The language the app opens in on a phone set to [phone], in Android's resource words. */
    private fun languageOn(phone: String): String {
        RuntimeEnvironment.setQualifiers(phone)
        return appChoicesFor(context).locales.toLanguageTags()
    }

    @Test
    fun `a phone's own language is used with its country`() {
        assertEquals("sv-FI", languageOn("sv-rFI"))
        assertEquals("en-GB", languageOn("en-rGB"))
    }

    @Test
    fun `both kinds of Norwegian open in Bokmål`() {
        assertEquals("nb-NO", languageOn("nn-rNO"))
        assertEquals("nb-NO", languageOn("nb-rNO"))
    }

    @Test
    fun `a phone in a language the app doesn't have opens in English`() = assertEquals("en", languageOn("fi-rFI"))

    @Test
    fun `the language picked in Settings wins over the phone's`() {
        context.getSharedPreferences("app-choices", Context.MODE_PRIVATE).edit().putString("language", "da").commit()
        assertEquals("da", languageOn("sv-rSE"))
    }
}
