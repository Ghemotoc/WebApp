/*
 * Asking a parent or guardian to agree (S1-E16-21; the website's
 * src/features/parent-consent/api/parentConsent.ts).
 * Who calls it: ParentConsentFlow and Home, through GhemotocBackend.parentConsent.
 * What it calls next: my_parental_consent() for the state, and the website's
 * /api/parent-consent/request, which makes the link and emails it. The app never sees the link.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.jsonObject
import tech.ghemotoc.core.api.ConsentFailure
import tech.ghemotoc.core.api.ConsentRequest
import tech.ghemotoc.core.database.MyParentalConsentRpc

/** Where the request to a parent stands. */
@Serializable
enum class ConsentStatus {
    @SerialName("waiting") Waiting,

    @SerialName("agreed") Agreed,

    @SerialName("refused") Refused,

    @SerialName("withdrawn") Withdrawn,
}

/**
 * What the member's page knows.
 *
 * @property needsConsent a parent has to agree, now or once [graceUntil] has passed.
 * @property status the latest request, or null before the first email.
 * @property language "ro" or "en": the language of the last email.
 * @property deadline when the account is deleted if nobody agrees (ISO 8601), or null.
 */
@Serializable
data class ParentConsent(
    val outcome: String = "",
    @SerialName("needs_consent") val needsConsent: Boolean = false,
    @SerialName("grace_until") val graceUntil: String? = null,
    val status: ConsentStatus? = null,
    @SerialName("parent_email") val parentEmail: String? = null,
    val language: String? = null,
    @SerialName("sent_at") val sentAt: String? = null,
    @SerialName("decided_at") val decidedAt: String? = null,
    val deadline: String? = null,
) {
    // Written by hand so a log can never hold the parent's address (rule 12).
    override fun toString(): String = "ParentConsent($status)"
}

/** Reads and sends the request to a parent. */
class ParentConsentRepository internal constructor(private val calls: DatabaseCalls, private val website: WebsiteCalls) {
    /** Where the request stands now. */
    suspend fun read(): DataResult<ParentConsent> =
        calls.call(MyParentalConsentRpc.NAME, null, ParentConsent.serializer())

    /** Emails a parent or guardian. @return null once it is sent, or the plain reason it wasn't. */
    suspend fun ask(request: ConsentRequest): ConsentFailure.Error? {
        val body = DataJson.encodeToJsonElement(ConsentRequest.serializer(), request).jsonObject
        return when (val sent = website.post("/api/parent-consent/request", body)) {
            is DataResult.Failure ->
                if (sent.problem == DataProblem.SignedOut) ConsentFailure.Error.SIGNED_OUT else ConsentFailure.Error.UNAVAILABLE
            is DataResult.Success -> when {
                sent.value.isSuccess -> null
                else -> readWebsiteJson(ConsentFailure.serializer(), sent.value.body)?.error ?: ConsentFailure.Error.UNAVAILABLE
            }
        }
    }
}
