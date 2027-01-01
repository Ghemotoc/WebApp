/*
 * Makes the ZIP with everything an account holds and keeps it for seven days (S1-E16-41; board J13;
 * GDPR art. 15 and 20; the website's src/features/data-export/lib/runDataExport.ts).
 *
 * The ZIP is made on the phone. It holds a guide, data.json, every story and its plan as Word and
 * PDF, and the library as a spreadsheet.
 * Who calls it: DataCopyModel.
 * What it calls next: OwnDataRepository for the data, DataCopyRepository for the finished ZIP.
 */
package tech.ghemotoc.ui.ownfiles

import kotlin.time.Clock
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okio.Buffer
import okio.ByteString
import okio.ByteString.Companion.encodeUtf8
import tech.ghemotoc.data.DataCopyRepository
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.OwnData
import tech.ghemotoc.data.OwnDataRepository
import tech.ghemotoc.data.OwnRecords
import tech.ghemotoc.ui.bookfile.ZipDate
import tech.ghemotoc.ui.bookfile.ZipWriter
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.dataExport__guide__fileName

private const val DATA_NAME = "data.json"
private const val LIBRARY_NAME = "library.csv"
private const val STORIES_FOLDER = "stories"

/** Makes a copy. @property words the app's words, for the guide and the files. */
internal class DataCopyMaker(
    private val ownData: OwnDataRepository,
    private val copies: DataCopyRepository,
    private val words: FileWords,
) {
    private val writer = OwnFileWriter(ownData)

    /** Asks for a copy, makes it and keeps it. TooMany after the third in an hour. */
    suspend fun make(): DataResult<Unit> {
        val copy = when (val asked = copies.open()) {
            is DataResult.Failure -> return asked
            is DataResult.Success -> asked.value
        }
        return when (val data = ownData.everything()) {
            is DataResult.Failure -> data
            is DataResult.Success -> copies.keep(copy, zipOf(data.value), data.value.records.liveStories.size)
        }
    }

    /** The whole ZIP. */
    internal suspend fun zipOf(data: OwnData): ByteArray {
        val file = Buffer()
        val zip = ZipWriter(file, ZipDate.from(Clock.System.now().toString().substringBefore('.').removeSuffix("Z") + "Z"))
        // Step 1: the guide first, so it is the first name a ZIP app shows.
        zip.put(words.text(Res.string.dataExport__guide__fileName), dataGuide(data.whole, data.records, words).encodeUtf8())
        zip.put(DATA_NAME, withContext(Dispatchers.Default) { dataFile(data.whole).encodeUtf8() })
        // Step 2: each story and its plan. Two stories never write to one name.
        val taken = mutableSetOf<String>()
        data.records.liveStories.forEach { story ->
            val name = freeName(fileNameOfSlug(story.slug), taken)
            zip.putBoth("$STORIES_FOLDER/$name", storyFile(story, data.records.chaptersOf(story), data.records, words), data.records)
            zip.putBoth("$STORIES_FOLDER/$name-plan", planFile(story, data.records, words), data.records)
        }
        // Step 3: the library, when a story is on a shelf.
        if (data.records.library.isNotEmpty()) zip.put(LIBRARY_NAME, libraryFile(data.records.library, words).encodeUtf8())
        zip.finish()
        return file.readByteArray()
    }

    /** [file] as Word and as PDF. A PDF this phone's fonts can't write is left out; the Word file holds the same text. */
    private suspend fun ZipWriter.putBoth(name: String, file: OwnFile, records: OwnRecords) {
        val pictures = writer.picturesOf(listOf(file), records.tables)
        // Both are packed inside already.
        put("$name.${OwnFormat.WORD.ending}", writer.word(file, pictures), isCompressed = false)
        writer.pdf(file, pictures)?.let { put("$name.${OwnFormat.PDF.ending}", it, isCompressed = false) }
    }

    /** Packing takes a moment, so it never holds the screen up. */
    private suspend fun ZipWriter.put(name: String, content: ByteString, isCompressed: Boolean = true) =
        withContext(Dispatchers.Default) { add(name, content, isCompressed) }
}

/** [name], or "name-2" when a story before it has it. */
fun freeName(name: String, taken: MutableSet<String>): String {
    val free = generateSequence(1) { it + 1 }.map { if (it == 1) name else "$name-$it" }.first { it !in taken }
    taken += free
    return free
}
