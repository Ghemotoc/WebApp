/*
 * Tests for the leaked-password check (APPS-3e): the same cases as the website's
 * src/features/auth/lib/passwordLeak.test.ts.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** The SHA-1 of "password" after its first 5 characters, 5BAA6. */
internal const val REST_OF_PASSWORD_HASH = "1E4C9B93F3F0682250B6CF8331B7EE68FD8"

class PasswordLeakTest {
    @Test
    fun onlyTheFirstFiveCharactersOfTheHashAreSent() = runTest {
        val sent = mutableListOf<String>()
        val source = LeakedHashSource { prefix ->
            sent.add(prefix)
            "AAAA:1\r\n$REST_OF_PASSWORD_HASH:9545824"
        }
        assertTrue(source.hasLeaked("password"))
        assertEquals(listOf("5BAA6"), sent)
    }

    @Test
    fun aPasswordThatIsNotListedIsFine() = runTest {
        assertFalse(LeakedHashSource { "AAAA:1" }.hasLeaked("password"))
    }

    @Test
    fun paddingRowsWithACountOfZeroAreNotLeaks() = runTest {
        assertFalse(LeakedHashSource { "$REST_OF_PASSWORD_HASH:0" }.hasLeaked("password"))
    }

    @Test
    fun anUnreachableCheckNeverStopsJoining() = runTest {
        assertFalse(LeakedHashSource { null }.hasLeaked("password"))
    }
}
