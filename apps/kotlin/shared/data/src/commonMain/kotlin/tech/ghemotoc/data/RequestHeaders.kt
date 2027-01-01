/*
 * What every question to the database says beside the question itself (S1-E16-61): that it comes from an
 * app (S1-E5-53), the signed country, and what a visitor answered on an age question. The one place
 * for it, so no call can miss a part.
 * Who calls it: databaseClient() in GhemotocBackend.kt hangs headersPlugin() on the whole client, so
 * function calls, table reads and files all have them.
 * What it calls next: ReaderCountry and VisitorAnswers.
 */
package tech.ghemotoc.data

import io.ktor.client.plugins.api.ClientPlugin
import io.ktor.client.plugins.api.createClientPlugin

/** The name viewer_country() reads the signed country under. */
private const val COUNTRY_HEADER = "X-Viewer-Country"

/** Says that an app asks, for works that are shown on the website only (S1-E5-53). */
private const val APP_HEADER = "X-Client-App"

/** Puts the headers together. */
internal class RequestHeaders(private val visitor: VisitorAnswers, private val country: ReaderCountry) {
    /** The headers for the next request. A country that isn't known is left out. */
    suspend fun next(): Map<String, String> {
        val token = country.token()
        return buildMap {
            put(APP_HEADER, "yes")
            putAll(visitor.headers())
            if (token != null) put(COUNTRY_HEADER, token)
        }
    }

    /** A new country for a chapter that came back empty. @return true when one came. */
    suspend fun freshCountry(): Boolean = country.fresh()
}

/** Adds [headers] to every request of a client, read afresh each time. */
internal fun headersPlugin(headers: RequestHeaders): ClientPlugin<Unit> = createClientPlugin("GhemotocHeaders") {
    onRequest { request, _ -> headers.next().forEach { (name, value) -> request.headers[name] = value } }
}
