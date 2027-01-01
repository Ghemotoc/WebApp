/*
 * The country of this connection, for joining and for reading (ReaderCountry, S1-E16-61), with the province or state in Canada and the US (REGION-1), signed by the website (APPS-3c).
 * Who calls it: SignUpRepository and ReaderCountry. What it calls next: GET /api/signup-context on the website
 * (functions/api/signup-context.ts), the only place that can see and sign the country.
 *
 * Nobody types a country (Robert, 12 Dec 2026), and the database reads only the signed token, so
 * an app can't claim another country. The scrambled address in ipToken is never the address itself.
 */
package tech.ghemotoc.data

import io.ktor.client.HttpClient
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.request.get
import io.ktor.client.statement.bodyAsText
import io.ktor.http.isSuccess
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.GhemotocBrand

/** How long to wait for the website before going on without a country, in milliseconds. */
private const val CONNECTION_TIMEOUT_MILLIS = 10_000L

/**
 * What the website says about this connection; every part is null when it isn't known.
 * @property country the two-letter country code.
 * @property token the signed country, sent with the sign-up.
 * @property region the province or state in Canada and the US, where some have ages of their own.
 * @property regionToken the signed province or state, sent with the sign-up.
 * @property ipToken the signed, scrambled address, kept 30 days to spot a returning banned account.
 */
@Serializable
data class SignUpConnection(
    val country: String? = null,
    val token: String? = null,
    val region: String? = null,
    val regionToken: String? = null,
    val ipToken: String? = null,
)

/** Reads where this device is. */
fun interface ConnectionSource {
    /** The connection, or an empty one when the website can't be reached (the website's own rule). */
    suspend fun read(): SignUpConnection
}

/** [ConnectionSource] from the website. */
internal class WebsiteConnectionSource(private val siteUrl: String = GhemotocBrand.siteUrl) : ConnectionSource {
    override suspend fun read(): SignUpConnection {
        val answer = runCatchingData { fetch() }
        return if (answer is DataResult.Success) answer.value else SignUpConnection()
    }

    /** One request with its own client, closed straight after: it is asked for three times an hour at most. */
    private suspend fun fetch(): SignUpConnection {
        val client = HttpClient { install(HttpTimeout) { requestTimeoutMillis = CONNECTION_TIMEOUT_MILLIS } }
        try {
            val response = client.get("$siteUrl/api/signup-context")
            if (!response.status.isSuccess()) return SignUpConnection()
            return DataJson.decodeFromString(SignUpConnection.serializer(), response.bodyAsText())
        } finally {
            client.close()
        }
    }
}
