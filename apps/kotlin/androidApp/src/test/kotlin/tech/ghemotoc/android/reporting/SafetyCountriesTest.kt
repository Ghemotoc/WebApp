/* The help numbers of another country (S1-E16-30): the list, its order and what a choice shows. */
package tech.ghemotoc.android.reporting

import android.app.Application
import android.os.Looper
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.android.pictures.FixedSession
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.coveredCountries
import tech.ghemotoc.ui.reporting.ReportViewModel
import tech.ghemotoc.ui.reporting.countryChoices

/** Holds Romania's number for the reader and Brazil's two; every other country can't be read. */
private object HelpNumberDatabase : DatabaseCalls {
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val rows = when (args?.get("wanted_country")?.jsonPrimitive?.content) {
            null -> listOf(number("RO", "112"))
            "BR" -> listOf(number("BR", "190"), number("BR", "192"))
            else -> return DataResult.Failure(DataProblem.Offline)
        }
        return DataResult.Success(DataJson.decodeFromString(result, rows.joinToString(",", "[", "]")))
    }

    private fun number(country: String, digits: String) =
        """{"country_code":"$country","kind":"emergency","label":"$digits","phone_number":"$digits","link":null}"""
}

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = Application::class)
class SafetyCountriesTest {
    private val backend = GhemotocBackend.forTesting(FixedSession(true), HelpNumberDatabase)
    private val model = ReportViewModel(backend.reports, backend.safetyContacts)

    /** Lets every answer arrive. */
    private fun settle() = shadowOf(Looper.getMainLooper()).idle()

    @Test
    fun `every covered country is in the list once, Romania first`() {
        val codes = countryChoices("en").map { it.value }
        assertEquals("RO", codes.first())
        assertEquals(coveredCountries.sorted(), codes.sorted())
    }

    @Test
    fun `the names follow the alphabet of the reader's language`() {
        // Österreich stands beside O in German; Österrike comes last in Swedish.
        assertTrue(countryChoices("de").last().value != "AT")
        assertEquals("Österrike", countryChoices("sv").last().name)
    }

    @Test
    fun `picking Brazil shows its two emergency numbers`() {
        settle()
        assertEquals("RO", model.contacts.value?.countryCode)
        model.pickCountry("BR")
        settle()
        assertEquals("BR", model.pickedCountry.value)
        assertEquals(listOf("190", "192"), model.contacts.value?.contacts?.map { it.phoneNumber })
    }

    @Test
    fun `numbers that can't be read never leave another country's on screen`() {
        settle()
        model.pickCountry("FR")
        settle()
        assertEquals("FR", model.pickedCountry.value)
        assertNull(model.contacts.value)
    }
}
