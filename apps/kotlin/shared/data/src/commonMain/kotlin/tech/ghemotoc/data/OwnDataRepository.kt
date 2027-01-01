/*
 * Reads what a file of the member's own work is made from (S1-E16-41; stories S1-E13-02 and
 * S1-E17-34 on the website).
 * Who calls it: the Download sheets of a story and of its Atlas, and the copy of the whole
 * account, through GhemotocBackend.ownData.
 * What it calls next: my_data_export() and atlas_download(), and Storage for the pictures.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.database.AtlasDownloadRpc
import tech.ghemotoc.core.database.MyDataExportRpc

@Serializable
private data class AtlasSeriesName(val name: String)

@Serializable
private data class AtlasDownloadAnswer(val series: AtlasSeriesName? = null, val books: List<AtlasBook> = emptyList())

/** Reads the member's own data for files made on this phone. */
class OwnDataRepository(private val calls: DatabaseCalls, private val files: AccountFiles) {
    /** The member's whole data file. Years of writing take a moment to read, so it never holds the screen up. */
    suspend fun everything(): DataResult<OwnData> =
        when (val answer = calls.call(MyDataExportRpc.NAME, null, JsonObject.serializer())) {
            is DataResult.Failure -> answer
            is DataResult.Success -> withContext(Dispatchers.Default) { recordsOf(answer.value) }
        }

    private fun recordsOf(whole: JsonObject): DataResult<OwnData> = try {
        DataResult.Success(OwnData(whole, DataJson.decodeFromJsonElement(OwnRecords.serializer(), whole)))
    } catch (_: SerializationException) {
        // An answer this app can't read is a fault of ours, never a crash.
        DataResult.Failure(DataProblem.ServerError)
    }

    /**
     * The Atlas of a story, or of every book of its series, in the series' order.
     *
     * A refusal with the hint "premium" means that this account can't download an Atlas.
     */
    suspend fun atlas(storySlug: String, isWholeSeries: Boolean): DataResult<AtlasBooks> =
        calls.ask(
            AtlasDownloadRpc.NAME,
            AtlasDownloadRpc.Args(storySlug, isWholeSeries),
            AtlasDownloadRpc.Args.serializer(),
            AtlasDownloadAnswer.serializer(),
        ).map { AtlasBooks(it.series?.name, it.books) }

    /** The bytes of a picture, or null when it can't be read: a moderator took it down, or the phone is offline. */
    suspend fun picture(bucket: String, path: String): ByteArray? =
        (files.read(bucket, path) as? DataResult.Success)?.value
}
