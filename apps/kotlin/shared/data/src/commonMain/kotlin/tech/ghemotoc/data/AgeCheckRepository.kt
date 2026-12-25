/*
 * The member's own age check (S1-E16-21; the website's src/features/age-check/api/ageCheck.ts).
 * Who calls it: AgeCheckFlow and Home, through GhemotocBackend.ageCheck.
 * What it calls next: my_age_check() for the state, and the website's /api/age-check/start, which
 * opens a check at Didit with a key the apps never see.
 *
 * The database decides who needs a check and what a result opens. The app only asks and shows.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import tech.ghemotoc.core.api.AgeCheckFailure
import tech.ghemotoc.core.api.AgeCheckStartResponse
import tech.ghemotoc.core.database.AgeCheckResult
import tech.ghemotoc.core.database.MyAgeCheckRpc

/**
 * Where the check stands.
 *
 * @property result the stored result; it is [AgeCheckResult.PENDING] before one arrives.
 * @property isChecking a check was started and its result hasn't arrived.
 * @property needsCheck the account waits for a check before it can write.
 */
@Serializable
data class AgeCheck(
    val outcome: String = "",
    val result: AgeCheckResult = AgeCheckResult.PENDING,
    @SerialName("can_start") val canStart: Boolean = false,
    @SerialName("is_checking") val isChecking: Boolean = false,
    @SerialName("needs_check") val needsCheck: Boolean = false,
    @SerialName("can_ask_manual") val canAskManual: Boolean = false,
    @SerialName("manual_check") val manualCheck: ManualAgeCheck? = null,
    val proof: AgeProof? = null,
)

/**
 * A check by a person.
 * @property status "open" while it waits, or what was decided.
 * @property reason why it was refused.
 */
@Serializable
data class ManualAgeCheck(val status: String, val reason: String? = null) {
    /** Nobody has decided yet. */
    val isOpen: Boolean get() = status == "open"

    /** The person couldn't confirm the age. */
    val isRefused: Boolean get() = status == "refused"
}

/**
 * A document that shows the date of birth.
 *
 * @property canSend one may be sent now.
 * @property isDeletedWithout the account is deleted when none comes in 14 days. An answer that
 *   doesn't say counts as yes, as on the website, so nobody misses the date.
 */
@Serializable
data class AgeProof(
    @SerialName("can_send") val canSend: Boolean = false,
    @SerialName("is_deleted_without") val isDeletedWithout: Boolean = true,
    @SerialName("sent_at") val sentAt: String? = null,
    @SerialName("deleted_at") val deletedAt: String? = null,
) {
    /** It was sent, and a person hasn't decided yet. */
    val isWaiting: Boolean get() = sentAt != null && deletedAt == null
}

/** What came of starting a check. */
sealed interface AgeCheckStart {
    /** @property address the page to open; always https. */
    data class Opens(val address: String) : AgeCheckStart {
        // The address works like a key to this one check, so no log may hold it (rule 12).
        override fun toString(): String = "Opens"
    }

    /** No check, and the plain reason. */
    data class Refused(val reason: AgeCheckFailure.Error) : AgeCheckStart
}

/** Reads and starts the member's age check. */
class AgeCheckRepository internal constructor(private val calls: DatabaseCalls, private val website: WebsiteCalls) {
    /** Where the check stands now. */
    suspend fun read(): DataResult<AgeCheck> = calls.call(MyAgeCheckRpc.NAME, null, AgeCheck.serializer())

    /** Starts a check. "app" makes the website bring the member back to the app afterwards. */
    suspend fun start(): AgeCheckStart {
        val answer = when (val sent = website.post("/api/age-check/start", buildJsonObject { put("from", "app") })) {
            is DataResult.Success -> sent.value
            is DataResult.Failure -> return AgeCheckStart.Refused(reasonFor(sent.problem))
        }
        if (!answer.isSuccess) {
            val refusal = readWebsiteJson(AgeCheckFailure.serializer(), answer.body)
            return AgeCheckStart.Refused(refusal?.error ?: AgeCheckFailure.Error.UNAVAILABLE)
        }
        val address = readWebsiteJson(AgeCheckStartResponse.serializer(), answer.body)?.checkUrl.orEmpty()
        // Quinn's rule, 23 Dec 2026: only an encrypted page may ask for a face.
        if (!address.startsWith("https://")) return AgeCheckStart.Refused(AgeCheckFailure.Error.UNAVAILABLE)
        return AgeCheckStart.Opens(address)
    }
}

/** The reason to show when the website itself didn't answer. */
private fun reasonFor(problem: DataProblem): AgeCheckFailure.Error =
    if (problem == DataProblem.SignedOut) AgeCheckFailure.Error.SIGNED_OUT else AgeCheckFailure.Error.UNREACHABLE
