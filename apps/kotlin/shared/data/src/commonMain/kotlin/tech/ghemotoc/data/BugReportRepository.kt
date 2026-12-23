/*
 * Sending a bug report (S1-E16-22; on the website src/features/trial/, bundle TRIAL-FEEDBACK).
 * Who calls it: the Report a bug window, through GhemotocBackend.bugReports.
 * What it calls next: the website's /api/contact, which opens a support ticket and emails the
 * reference. The account's email, username and ID go with it, so the team can answer; the date of
 * birth and the age check never do.
 */
package tech.ghemotoc.data

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.jsonObject
import tech.ghemotoc.core.api.ContactRequest
import tech.ghemotoc.core.api.ContactResponse
import tech.ghemotoc.core.api.PageContext

/** The website's word for too many messages in a short time. */
private const val LIMITED = "limited"

/** What the website needs in a field the member chose not to fill. */
private const val NOT_SHARED = "not shared"

/** How the ticket says where the report comes from. */
private const val APP_PAGE = "app"

/**
 * The phone and the app, for the one who repairs it.
 *
 * @property device such as "Pixel 9 · Android 16 · ghemotoc 1.0.2".
 * @property screenSize such as "412 x 915".
 */
data class DeviceDetails(val device: String, val screenSize: String)

/** Who writes, as staff look an account up; row-level security answers with this member only. */
@Serializable
private data class SenderRow(val id: String, val handle: String? = null)

/** Why the website said no. */
@Serializable
private data class ContactRefusal(val error: String = "")

/** Sends bug reports. */
class BugReportRepository internal constructor(
    private val website: WebsiteCalls,
    private val auth: AuthCalls,
    private val tables: TableReads,
) {
    /**
     * Sends [message].
     *
     * @param device sent only when the member left the switch on; null says "not shared".
     * @param language "en" or "ro", for the email with the reference.
     * @return the reference to quote.
     */
    suspend fun send(message: String, device: DeviceDetails?, language: String): DataResult<String> {
        // Step 1: who writes. Without an address nobody could answer.
        val email = when (val answer = auth.accountEmails()) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value.current ?: return DataResult.Failure(DataProblem.SignedOut)
        }
        val sender = (tables.rows("profiles", "id,handle", SenderRow.serializer()) as? DataResult.Success)?.value?.firstOrNull()

        // Step 2: the report, in the shape the website's own form has.
        val request = ContactRequest(
            topic = ContactRequest.Topic.BUG_REPORT,
            message = message.trim(),
            email = email,
            language = if (language == "ro") ContactRequest.Language.RO else ContactRequest.Language.EN,
            handle = sender?.handle,
            userId = sender?.id,
            bugKind = ContactRequest.BugKind.BROKE,
            pageContext = PageContext(
                pagePath = APP_PAGE,
                browser = (device?.device ?: NOT_SHARED).take(BROWSER_MAX_LENGTH),
                screenSize = device?.screenSize ?: NOT_SHARED,
            ),
        )

        // Step 3: send it and read the reference.
        val body = DataJson.encodeToJsonElement(ContactRequest.serializer(), request).jsonObject
        return when (val sent = website.post("/api/contact", body)) {
            is DataResult.Failure -> sent
            is DataResult.Success -> referenceIn(sent.value)
        }
    }
}

/** The longest device line the website takes. */
private const val BROWSER_MAX_LENGTH = 120

/** The reference in the website's [answer], or why there is none. */
private fun referenceIn(answer: WebsiteAnswer): DataResult<String> {
    if (!answer.isSuccess) {
        val reason = readWebsiteJson(ContactRefusal.serializer(), answer.body)?.error
        return DataResult.Failure(if (reason == LIMITED) DataProblem.TooMany else DataProblem.ServerError)
    }
    val receipt = readWebsiteJson(ContactResponse.serializer(), answer.body)
    return receipt?.let { DataResult.Success(it.reference) } ?: DataResult.Failure(DataProblem.ServerError)
}
