/*
 * Says whether a new password is in a known data leak, without sending the password anywhere
 * (APPS-3e; the website's rule in src/features/auth/lib/passwordLeak.ts, story S1-E2-01, ADR 0003).
 * Who calls it: SignUpRepository, before it makes an account with a password.
 * What it calls next: POST /api/password-check on the website (server/password-check.ts), which
 * asks Have I Been Pwned.
 *
 * How: the app hashes the password, sends only the first 5 characters of the hash and gets back
 * every leaked hash that starts with them. It compares the rest here, on the device.
 */
package tech.ghemotoc.data

import io.ktor.client.HttpClient
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.client.statement.bodyAsText
import io.ktor.http.ContentType
import io.ktor.http.contentType
import io.ktor.http.isSuccess
import kotlinx.serialization.Serializable
import okio.ByteString.Companion.encodeUtf8
import tech.ghemotoc.core.GhemotocBrand

/** How many characters of the hash leave the device. */
private const val PREFIX_LENGTH = 5

/** How long a person waits for this check before joining goes on, in milliseconds. */
private const val LEAK_CHECK_TIMEOUT_MILLIS = 3_000L

/** Reads the leaked hashes that start with the same 5 characters. */
fun interface LeakedHashSource {
    /** Lines of "REST_OF_HASH:COUNT" for [prefix], or null when the check can't be reached. */
    suspend fun read(prefix: String): String?
}

/** [LeakedHashSource] from the website. */
internal class WebsiteLeakedHashSource(private val siteUrl: String = GhemotocBrand.siteUrl) : LeakedHashSource {
    override suspend fun read(prefix: String): String? {
        val answer = runCatchingData { fetch(prefix) }
        return if (answer is DataResult.Success) answer.value else null
    }

    /** One request with its own client, closed straight after: joining happens once. */
    private suspend fun fetch(prefix: String): String? {
        val client = HttpClient { install(HttpTimeout) { requestTimeoutMillis = LEAK_CHECK_TIMEOUT_MILLIS } }
        try {
            val response = client.post("$siteUrl/api/password-check") {
                contentType(ContentType.Application.Json)
                setBody(DataJson.encodeToString(PrefixQuestion.serializer(), PrefixQuestion(prefix)))
            }
            return if (response.status.isSuccess()) response.bodyAsText() else null
        } finally {
            client.close()
        }
    }
}

/** What the website is asked: 5 characters, never the password or its whole hash. */
@Serializable
private data class PrefixQuestion(val prefix: String)

/**
 * True when [password] is in a known leak. An unreachable check answers false: it protects the
 * person and never stops them from joining (the website's rule, NIST SP 800-63B).
 */
internal suspend fun LeakedHashSource.hasLeaked(password: String): Boolean {
    // Have I Been Pwned lists SHA-1 hashes, so the app has to use SHA-1 here. Nothing is stored.
    val hash = password.encodeUtf8().sha1().hex().uppercase()
    val leakedHashes = read(hash.take(PREFIX_LENGTH)) ?: return false
    return listsHash(leakedHashes, hash.drop(PREFIX_LENGTH))
}

/** Whether [leakedHashes] holds [restOfHash]; a count of 0 is padding, not a leak. */
private fun listsHash(leakedHashes: String, restOfHash: String): Boolean =
    leakedHashes.lineSequence().any { line ->
        val rest = line.trim().substringBefore(':')
        val count = line.trim().substringAfter(':', missingDelimiterValue = "").toLongOrNull() ?: 0
        rest == restOfHash && count > 0
    }
