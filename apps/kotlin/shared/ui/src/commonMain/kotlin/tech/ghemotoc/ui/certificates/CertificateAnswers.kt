/*
 * What the database answers about the member's certificates (S1-E16-25; the website's
 * src/features/certificates/).
 * Who calls it: CertificateRepository reads them; the certificate screens and the printed sheet
 * draw them.
 * What it calls next: my_certificates(), through the shared calls.
 */
package tech.ghemotoc.ui.certificates

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.core.database.MyCertificatesRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.classes.ClassResult
import tech.ghemotoc.ui.state.PageLoader

/** A writing contest's name in both languages. */
@Serializable
data class ContestName(val ro: String, val en: String)

/**
 * One certificate, as signed.
 *
 * @property penName the name it prints: the pen name or the username. A real name a teacher types
 *   for a school's own print is never stored, so it can't be here (CLAUDE.md rule 5).
 * @property className empty for a writing contest, which has no class.
 */
@Serializable
data class CertificateAnswer(
    val id: String,
    val code: String,
    @SerialName("programme_name") val programmeName: String,
    val result: ClassResult,
    @SerialName("class_name") val className: String? = null,
    @SerialName("school_name") val schoolName: String? = null,
    @SerialName("teacher_name") val teacherName: String? = null,
    @SerialName("signed_at") val signedAt: String,
    @SerialName("is_revoked") val isRevoked: Boolean = false,
    @SerialName("pen_name") val penName: String,
    @SerialName("is_contest") val isContest: Boolean = false,
    @SerialName("contest_name") val contestName: ContestName? = null,
    @SerialName("look_colour") val lookColour: String? = null,
)

/** Reads the member's certificates. */
class CertificateRepository(private val calls: DatabaseCalls) {
    /** Their own ones, newest first. */
    suspend fun mine(): DataResult<List<CertificateAnswer>> =
        calls.call(MyCertificatesRpc.NAME, null, ListSerializer(CertificateAnswer.serializer()))
}

/** Keeps the certificates while the phone turns or one of them is open on top. */
class CertificatesViewModel(backend: GhemotocBackend) : ViewModel() {
    private val certificates = CertificateRepository(backend.calls)

    /** The certificates; a visitor is asked to log in. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { isMember ->
        if (isMember) certificates.mine() else DataResult.Failure(DataProblem.SignedOut)
    }
}
