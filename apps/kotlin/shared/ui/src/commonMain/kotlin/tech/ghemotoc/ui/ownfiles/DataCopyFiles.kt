/*
 * The two data files of a member's copy: data.json, which other apps read, and library.csv, which a
 * spreadsheet opens (S1-E16-41; GDPR art. 15 and 20; the website's
 * src/features/data-export/lib/libraryForExport.ts).
 * Who calls it: DataCopyMaker.
 * What it calls next: nothing; tested in DataCopyFilesTest and in OwnFilesWalk, which looks inside a whole copy.
 */
package tech.ghemotoc.ui.ownfiles

import kotlinx.serialization.ExperimentalSerializationApi
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.ShelfEntry
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.dataExport__library__added
import tech.ghemotoc.ui.resources.dataExport__library__link
import tech.ghemotoc.ui.resources.dataExport__library__shelf
import tech.ghemotoc.ui.resources.dataExport__library__title
import tech.ghemotoc.ui.resources.dataExport__library__writer

/** Put first, so a spreadsheet reads the file as UTF-8 and ș stays ș. */
private const val BYTE_ORDER_MARK = "\uFEFF"

/** The letters of a date at the start of a moment: "2026-12-28". */
private const val DATE_LENGTH = 10

/** Two spaces a level, as the website writes it. */
@OptIn(ExperimentalSerializationApi::class)
private val readableJson = Json {
    prettyPrint = true
    prettyPrintIndent = "  "
}

/** data.json: [whole] as the database gave it, with a link beside each story of the library. */
fun dataFile(whole: JsonObject): String {
    val library = (whole["library"] as? JsonArray).orEmpty().map(::withLink)
    return readableJson.encodeToString(JsonElement.serializer(), JsonObject(whole + ("library" to JsonArray(library))))
}

private fun withLink(entry: JsonElement): JsonElement {
    if (entry !is JsonObject) return entry
    val path = (entry["path"] as? JsonPrimitive)?.contentOrNull
    return JsonObject(entry + ("link" to if (path == null) JsonNull else JsonPrimitive(GhemotocBrand.siteUrl + path)))
}

/** library.csv: a heading, then one line for each story on a shelf. */
internal suspend fun libraryFile(entries: List<ShelfEntry>, words: FileWords): String {
    val heading = listOf(
        words.text(Res.string.dataExport__library__shelf),
        words.text(Res.string.dataExport__library__title),
        words.text(Res.string.dataExport__library__writer),
        words.text(Res.string.dataExport__library__link),
        words.text(Res.string.dataExport__library__added),
    )
    val lines = entries.map { entry ->
        listOf(
            words.named("dataExport__library__shelves__", entry.shelf),
            entry.title,
            entry.writer,
            entry.path?.let { GhemotocBrand.siteUrl + it }.orEmpty(),
            entry.addedAt.take(DATE_LENGTH),
        )
    }
    return (listOf(heading) + lines).joinToString("", prefix = BYTE_ORDER_MARK) { it.joinToString(",", postfix = "\r\n", transform = ::cell) }
}

/** A cell as RFC 4180 writes it: in quotes when it holds a comma, a quote or a new line. */
private fun cell(value: String): String =
    if (value.any { it in ",\"\r\n" }) "\"${value.replace("\"", "\"\"")}\"" else value
