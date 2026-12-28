/*
 * New versions of the terms, waiting for the member's yes (S1-E16-37; on the website
 * src/features/legal/api/, story S1-E14-01).
 * Who calls it: TermsFlow in the shared screens and WriteAccessRepository, through GhemotocBackend.legalUpdates.
 * What it calls next: my_legal_documents_to_accept() and accept_current_legal_versions().
 *
 * Reading never waits for a yes. Posting does: is_active_member() says no until then.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.core.database.AcceptCurrentLegalVersionsRpc
import tech.ghemotoc.core.database.MyLegalDocumentsToAcceptRpc

/**
 * One document with a new version.
 *
 * @property slug its name in addresses, such as "terms".
 * @property version such as "1.2".
 * @property summary what changed, in a sentence, or null when the version doesn't say.
 */
@Serializable
data class LegalUpdate(
    @SerialName("document_slug") val slug: String,
    @SerialName("version_label") val version: String = "",
    @SerialName("change_summary") val summary: String? = null,
)

/** Reads what waits and records the yes. */
class LegalUpdateRepository internal constructor(private val calls: DatabaseCalls) {
    /** The documents to accept, in the order of the Legal pages; none when nothing changed. */
    suspend fun waiting(): DataResult<List<LegalUpdate>> =
        calls.call(MyLegalDocumentsToAcceptRpc.NAME, null, ListSerializer(LegalUpdate.serializer()))

    /**
     * Accepts the newest version of [updates].
     *
     * @param language the app's language, so the yes is kept with the text the member read (GDPR art. 7(1)).
     */
    suspend fun accept(updates: List<LegalUpdate>, language: String): DataResult<Unit> {
        val args = AcceptCurrentLegalVersionsRpc.Args(updates.map { it.slug }, language)
        return calls.call(
            AcceptCurrentLegalVersionsRpc.NAME,
            args,
            AcceptCurrentLegalVersionsRpc.Args.serializer(),
            AcceptCurrentLegalVersionsRpc.result,
        ).map { }
    }
}
