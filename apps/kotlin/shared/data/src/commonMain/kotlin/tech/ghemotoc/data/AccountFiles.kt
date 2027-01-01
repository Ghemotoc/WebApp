/*
 * The private files of an account: a picture's bytes for a document, and the copies of the whole
 * account (S1-E16-41; the website's downloadPicture(), uploadExportFile() and the functions beside
 * them in src/features/data-export/api/dataExport.ts).
 * Who calls it: DataCopyRepository and OwnDataRepository.
 * What it calls next: Supabase Storage, under each bucket's own access rules.
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.storage.storage
import io.ktor.http.ContentType
import io.ktor.http.encodeURLParameter
import kotlin.time.Duration
import kotlin.time.Duration.Companion.seconds

/** The private bucket of the copies. */
private const val COPIES = "exports"

/** How long the address of a copy works: only long enough for the phone's browser to start. */
private val COPY_ADDRESS_LIFE: Duration = 60.seconds

/** Reads and keeps private files. */
interface AccountFiles {
    /** The bytes of the file at [path] in [bucket]. */
    suspend fun read(bucket: String, path: String): DataResult<ByteArray>

    /** Keeps the ZIP [bytes] under the name the account gave the copy. */
    suspend fun sendCopy(name: String, bytes: ByteArray): DataResult<Unit>

    /** Deletes the files of older copies. */
    suspend fun deleteCopies(names: List<String>): DataResult<Unit>

    /** An address that downloads a copy as [savedName]. */
    suspend fun copyAddress(name: String, savedName: String): DataResult<String>
}

/** [AccountFiles] through the Supabase client. */
internal class SupabaseAccountFiles(private val client: SupabaseClient) : AccountFiles {
    private val copies get() = client.storage.from(COPIES)

    override suspend fun read(bucket: String, path: String): DataResult<ByteArray> =
        runCatchingData { client.storage.from(bucket).downloadAuthenticated(path) }

    override suspend fun sendCopy(name: String, bytes: ByteArray): DataResult<Unit> = runCatchingData {
        copies.upload(name, bytes) { contentType = ContentType.Application.Zip }
        Unit
    }

    override suspend fun deleteCopies(names: List<String>): DataResult<Unit> = runCatchingData {
        if (names.isNotEmpty()) copies.delete(names)
    }

    override suspend fun copyAddress(name: String, savedName: String): DataResult<String> = runCatchingData {
        val address = copies.createSignedUrl(name, COPY_ADDRESS_LIFE)
        // Storage reads the file's name from this part of the address (the website's `download` option).
        "$address&download=${savedName.encodeURLParameter()}"
    }
}

/** For previews and builds without a database: no file can be reached. */
internal object UnavailableAccountFiles : AccountFiles {
    private val failure = DataResult.Failure(DataProblem.ServerError)

    override suspend fun read(bucket: String, path: String): DataResult<ByteArray> = failure
    override suspend fun sendCopy(name: String, bytes: ByteArray): DataResult<Unit> = failure
    override suspend fun deleteCopies(names: List<String>): DataResult<Unit> = failure
    override suspend fun copyAddress(name: String, savedName: String): DataResult<String> = failure
}
