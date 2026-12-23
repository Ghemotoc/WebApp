package tech.ghemotoc.data

import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.SafetyContactKind
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs

private const val ROMANIA =
    """[{"country_code":"RO","kind":"emergency","label":"112","phone_number":"112","link":null}]"""
private const val DIRECTORIES =
    """[{"country_code":null,"kind":"child_helpline","label":"Directory","link":"https://example.test"}]"""

class SafetyContactRepositoryTest {
    @Test
    fun aMemberGetsTheContactsOfTheirOwnCountryWithoutAskingTheWebsite() = runTest {
        val calls = FakeDatabaseCalls(ROMANIA)
        val answer = SafetyContactRepository(calls) { error("The website isn't needed.") }.forReader()

        val found = assertIs<DataResult.Success<SafetyContacts>>(answer).value
        assertEquals("RO", found.countryCode)
        assertEquals(SafetyContactKind.EMERGENCY, found.contacts.single().kind)
        assertEquals("112", found.contacts.single().phoneNumber)
        assertFalse(calls.sentArgs.single()!!.containsKey("wanted_country"))
    }

    @Test
    fun aSignedOutReaderGetsTheCountryOfTheConnection() = runTest {
        val calls = FakeDatabaseCalls(DIRECTORIES)
        SafetyContactRepository(calls) { SignUpConnection(country = "IE") }.forReader()
        assertEquals("IE", calls.sentArgs.last()!!.getValue("wanted_country").jsonPrimitive.content)
    }

    @Test
    fun anUnknownConnectionStillShowsTheDirectories() = runTest {
        val calls = FakeDatabaseCalls(DIRECTORIES)
        val answer = SafetyContactRepository(calls) { SignUpConnection() }.forReader()
        val found = assertIs<DataResult.Success<SafetyContacts>>(answer).value
        assertEquals(null, found.countryCode)
        assertEquals("https://example.test", found.contacts.single().link)
    }

    @Test
    fun aWebsiteThatNeverAnswersStillShowsTheDirectories() = runTest {
        val calls = FakeDatabaseCalls(DIRECTORIES)
        val answer = SafetyContactRepository(calls) { awaitCancellation() }.forReader()
        val found = assertIs<DataResult.Success<SafetyContacts>>(answer).value
        assertEquals("Directory", found.contacts.single().label)
    }

    @Test
    fun aChosenCountryIsAskedForOnce() = runTest {
        val calls = FakeDatabaseCalls(DIRECTORIES)
        SafetyContactRepository(calls) { error("The reader already chose.") }.forReader("FR")
        assertEquals("FR", calls.sentArgs.single()!!.getValue("wanted_country").jsonPrimitive.content)
    }
}
