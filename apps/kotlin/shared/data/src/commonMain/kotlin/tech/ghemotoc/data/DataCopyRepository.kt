/*
 * The copies of the whole account: asks for a new one, keeps its file and gives it back for seven
 * days (S1-E16-41; board J13; story S1-E13-02, runDataExport.ts on the website).
 *
 * The file is made on the phone. The account only keeps it, so the member can download it from any
 * device they log in on.
 * Who calls it: the Download data page, through GhemotocBackend.dataCopies.
 * What it calls next: request_data_export(), finish_data_export(), the member's rows of `exports`
 * and AccountFiles.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.database.FinishDataExportRpc
import tech.ghemotoc.core.database.RequestDataExportRpc

private const val COPIES = "exports"
private const val COPY_COLUMNS = "id,state,file_name,file_size,story_count,created_at,ready_at,expires_at"

/** The kind of a copy of the whole account; `exports` also holds stories the website made files of. */
private const val WHOLE_ACCOUNT = "all_my_data"

/** The state of a copy that can be downloaded. */
private const val READY = "ready"

/** One copy. @property isReady false while its file is still being made, on this phone or elsewhere. */
@Serializable
data class DataCopy(
    val id: String,
    private val state: String,
    @SerialName("file_name") val fileName: String,
    @SerialName("file_size") val bytes: Long? = null,
    @SerialName("story_count") val storyCount: Int? = null,
    @SerialName("created_at") val createdAt: String,
    @SerialName("ready_at") val readyAt: String? = null,
    @SerialName("expires_at") val expiresAt: String? = null,
) {
    val isReady: Boolean get() = state == READY
}

/** A copy the account waits for. @property fileName the name its file is kept under. */
@Serializable
data class OpenCopy(@SerialName("export_id") val id: String, @SerialName("file_name") val fileName: String)

/** Keeps the copies of the account. */
class DataCopyRepository(
    private val calls: DatabaseCalls,
    private val tables: TableReads,
    private val files: AccountFiles,
) {
    /** The copies the account knows, the newest first. */
    suspend fun copies(): DataResult<List<DataCopy>> =
        tables.rowsWhere(COPIES, COPY_COLUMNS, "kind", WHOLE_ACCOUNT, DataCopy.serializer())
            .map { rows -> rows.sortedByDescending { it.createdAt } }

    /** Asks for a new copy. TooMany after the third in an hour. */
    suspend fun open(): DataResult<OpenCopy> =
        calls.call(RequestDataExportRpc.NAME, null as JsonObject?, OpenCopy.serializer())

    /**
     * Keeps the finished ZIP for seven days, and only this one.
     *
     * @param storyCount how many stories it holds.
     */
    suspend fun keep(copy: OpenCopy, zip: ByteArray, storyCount: Int): DataResult<Unit> {
        // Step 1: the older files, while the account still knows their names. One that stays is
        // deleted by the nightly clean-up, so a failure here stops nothing.
        val older = (copies() as? DataResult.Success)?.value.orEmpty().filter { it.isReady }.map { it.fileName }
        // Step 2: the new file, and the account's yes to it.
        return files.sendCopy(copy.fileName, zip).then {
            val args = FinishDataExportRpc.Args(copy.id, storyCount.toDouble())
            calls.call(FinishDataExportRpc.NAME, args, FinishDataExportRpc.Args.serializer(), JsonElement.serializer())
        }.map { files.deleteCopies(older) }.map { }
    }

    /** An address that downloads a ready copy as [savedName]; it works for one minute. */
    suspend fun address(copy: DataCopy, savedName: String): DataResult<String> = files.copyAddress(copy.fileName, savedName)
}
