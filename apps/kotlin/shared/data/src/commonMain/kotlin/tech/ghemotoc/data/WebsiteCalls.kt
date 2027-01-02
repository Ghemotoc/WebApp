/*
 * The few steps the website's own server does for a signed-in member (S1-E16-21): starting an age
 * check and emailing a parent. They need a secret that never leaves that server.
 * Who calls it: AgeCheckRepository, ParentConsentRepository and, without a sign-in, WordMeaningRepository.
 * What it calls next: POST /api/… on the website.
 *
 * Nothing sent or answered here is ever logged: it holds addresses, a sign-in and words (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.auth
import io.ktor.client.HttpClient
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.request.bearerAuth
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.client.statement.bodyAsText
import io.ktor.http.ContentType
import io.ktor.http.contentType
import io.ktor.http.isSuccess
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.GhemotocBrand

/** How long to wait for the website, in milliseconds. It asks another service meanwhile. */
private const val WEBSITE_TIMEOUT_MILLIS = 20_000L

/**
 * What the website answered.
 * @property isSuccess whether it did what was asked.
 * @property body its JSON: the result, or the reason it said no.
 */
class WebsiteAnswer(val isSuccess: Boolean, val body: String)

/** Asks the website's server. */
fun interface WebsiteCalls {
    /**
     * Sends [body] to [path], such as "/api/age-check/start", as the signed-in member.
     *
     * @return the answer, a refusal included; a failure only when nobody is signed in or no answer came.
     */
    suspend fun post(path: String, body: JsonObject): DataResult<WebsiteAnswer>

    /**
     * The same without saying who asks, signed in or not (S1-E4-18b).
     *
     * @return the answer, a refusal included; a failure only when no answer came.
     */
    suspend fun postAsNobody(path: String, body: JsonObject): DataResult<WebsiteAnswer> = DataResult.Failure(DataProblem.ServerError)
}

/** [WebsiteCalls] with the session of [client]. */
internal class SignedInWebsiteCalls(
    private val client: SupabaseClient,
    private val siteUrl: String = GhemotocBrand.siteUrl,
) : WebsiteCalls {
    override suspend fun post(path: String, body: JsonObject): DataResult<WebsiteAnswer> {
        val signIn = client.auth.currentAccessTokenOrNull() ?: return DataResult.Failure(DataProblem.SignedOut)
        return runCatchingData { send(path, body, signIn) }
    }

    override suspend fun postAsNobody(path: String, body: JsonObject): DataResult<WebsiteAnswer> =
        runCatchingData { send(path, body, signIn = null) }

    /** One request with its own client, closed straight after: these steps are rare. */
    private suspend fun send(path: String, body: JsonObject, signIn: String?): WebsiteAnswer {
        val website = HttpClient { install(HttpTimeout) { requestTimeoutMillis = WEBSITE_TIMEOUT_MILLIS } }
        try {
            val response = website.post("$siteUrl$path") {
                signIn?.let(::bearerAuth)
                contentType(ContentType.Application.Json)
                setBody(body.toString())
            }
            return WebsiteAnswer(response.status.isSuccess(), response.bodyAsText())
        } finally {
            website.close()
        }
    }
}

/** For previews and builds without a database: nobody answers. */
internal object UnavailableWebsiteCalls : WebsiteCalls {
    override suspend fun post(path: String, body: JsonObject): DataResult<WebsiteAnswer> =
        DataResult.Failure(DataProblem.ServerError)
}

/** Reads [text] as one of the website's own shapes, or null when it is something else, such as an error page. */
internal fun <T> readWebsiteJson(shape: KSerializer<T>, text: String): T? =
    try {
        DataJson.decodeFromString(shape, text)
    } catch (_: SerializationException) {
        null
    }
