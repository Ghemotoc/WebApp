/*
 * The countries of "Popular in" and where the choice starts (S1-E16-116; the website's usePopularIn.ts,
 * MARKETS-2d; Robert, 30 Nov 2026: every country with at least one member).
 * Who calls it: BrowseRepository, and the Filter window of the Popular list.
 * What it calls next: popular_in_countries_with_members(), which answers codes and never how many, then
 * the member's own country from my_onboarding(), or the country of this connection.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.withTimeoutOrNull
import tech.ghemotoc.core.database.PopularInCountriesWithMembersRpc

/** How long the page waits for the connection's country before it starts on Everywhere. */
private const val COUNTRY_WAIT_MILLIS = 3_000L

/**
 * What a reader can choose between.
 *
 * @property countries the two-letter codes; empty when they can't be read, and then there is no choice.
 * @property start the reader's own country when it is one of them, or null for Everywhere.
 */
data class PopularPlaces(val countries: List<String> = emptyList(), val start: String? = null)

/** Reads the countries. Popular is whole without them, so a problem means Everywhere. */
class PopularPlacesRepository internal constructor(
    private val calls: DatabaseCalls,
    private val firstChoices: FirstChoicesRepository,
    private val connection: ConnectionSource,
) {
    /** The countries and where this reader starts. */
    suspend fun forReader(isMember: Boolean): PopularPlaces = coroutineScope {
        val own = async { ownCountry(isMember) }
        val countries = countries()
        PopularPlaces(countries, own.await().takeIf { it in countries })
    }

    /** Every country at least one member lives in. */
    suspend fun countries(): List<String> {
        val answer = calls.call(PopularInCountriesWithMembersRpc.NAME, null, PopularInCountriesWithMembersRpc.result)
        return if (answer is DataResult.Success) answer.value else emptyList()
    }

    /** The country the member says they live in; for a visitor, or an account without one, the connection's. */
    private suspend fun ownCountry(isMember: Boolean): String? {
        val mine = if (isMember) firstChoices.mine() else null
        val fromAccount = (mine as? DataResult.Success)?.value?.countryCode
        return (fromAccount ?: withTimeoutOrNull(COUNTRY_WAIT_MILLIS) { connection.read() }?.country)?.uppercase()
    }
}
