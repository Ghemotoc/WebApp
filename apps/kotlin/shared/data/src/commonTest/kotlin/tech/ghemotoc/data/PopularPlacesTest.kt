/*
 * Tests the countries of "Popular in" and where the choice starts (S1-E16-116; MARKETS-2d on the website).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlin.test.Test
import kotlin.test.assertEquals

private const val COUNTRIES = """["GB","RO","SE"]"""

class PopularPlacesTest {
    /** Where the choice starts for somebody whose account says [account] and whose connection is in [here]. */
    private suspend fun start(isMember: Boolean, account: String?, here: String?): String? {
        val mine = """{"outcome":"ok","country_code":${account?.let { "\"$it\"" }}}"""
        val calls = DatabaseByName(mapOf("my_onboarding" to mine, "popular_in_countries_with_members" to COUNTRIES))
        return places(calls) { SignUpConnection(country = here) }.forReader(isMember).start
    }

    private fun places(calls: DatabaseCalls, connection: ConnectionSource) =
        PopularPlacesRepository(calls, FirstChoicesRepository(calls, NoTables), connection)

    @Test
    fun aMemberStartsOnTheirOwnCountryAndAVisitorOnTheConnections() = runTest {
        assertEquals("RO", start(isMember = true, account = "RO", here = "SE"))
        assertEquals("SE", start(isMember = true, account = null, here = "se"))
        assertEquals("SE", start(isMember = false, account = "RO", here = "SE"))
    }

    @Test
    fun aCountryWithoutMembersAndAnUnknownOneStartOnEverywhere() = runTest {
        assertEquals(null, start(isMember = true, account = "JP", here = "SE"))
        assertEquals(null, start(isMember = false, account = null, here = null))
    }

    @Test
    fun aConnectionThatNeverAnswersDoesNotHoldThePage() = runTest {
        val calls = DatabaseByName(mapOf("popular_in_countries_with_members" to COUNTRIES))
        val places = places(calls) { awaitCancellation() }.forReader(isMember = false)
        assertEquals(PopularPlaces(listOf("GB", "RO", "SE"), null), places)
    }

    @Test
    fun countriesThatCannotBeReadLeaveNoChoice() = runTest {
        val places = places(DatabaseByName(emptyMap())) { SignUpConnection(country = "SE") }.forReader(isMember = false)
        assertEquals(PopularPlaces(), places)
    }
}

/** Nothing here reads a table. */
private object NoTables : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Failure(DataProblem.Offline)

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = DataResult.Failure(DataProblem.Offline)
}
