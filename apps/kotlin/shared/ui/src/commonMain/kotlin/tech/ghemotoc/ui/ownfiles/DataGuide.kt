/*
 * The guide that lies first in a member's data copy: what each file and each group holds
 * (S1-E16-41; IDEAS-2a; the website's src/features/data-export/lib/exportGuide.ts).
 *
 * The line about what a copy leaves out is the same for everyone, because a line that some people
 * get and others don't would tell them something (GDPR art. 12(4) and 15(4); S1-E10-32).
 * Who calls it: DataCopyMaker.
 * What it calls next: the app texts.
 */
package tech.ghemotoc.ui.ownfiles

import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.OwnRecords
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.dataExport__guide__empty
import tech.ghemotoc.ui.resources.dataExport__guide__filesHeading
import tech.ghemotoc.ui.resources.dataExport__guide__files__data
import tech.ghemotoc.ui.resources.dataExport__guide__files__library
import tech.ghemotoc.ui.resources.dataExport__guide__files__plans
import tech.ghemotoc.ui.resources.dataExport__guide__files__stories
import tech.ghemotoc.ui.resources.dataExport__guide__help
import tech.ghemotoc.ui.resources.dataExport__guide__intro
import tech.ghemotoc.ui.resources.dataExport__guide__leftOut
import tech.ghemotoc.ui.resources.dataExport__guide__partsHeading
import tech.ghemotoc.ui.resources.dataExport__guide__parts__account
import tech.ghemotoc.ui.resources.dataExport__guide__parts__format
import tech.ghemotoc.ui.resources.dataExport__guide__parts__library
import tech.ghemotoc.ui.resources.dataExport__guide__parts__tables
import tech.ghemotoc.ui.resources.dataExport__guide__parts__user_id
import tech.ghemotoc.ui.resources.dataExport__guide__tablesHeading
import tech.ghemotoc.ui.resources.dataExport__guide__title

/** The guide's text. @param whole the data file, whose groups the guide explains one by one. */
internal suspend fun dataGuide(whole: JsonObject, records: OwnRecords, words: FileWords): String {
    val contact = GhemotocBrand.contactEmail
    val sections = listOf(
        // Step 1: what the copy is, and what no copy holds.
        listOf(
            words.text(Res.string.dataExport__guide__title),
            "",
            words.text(Res.string.dataExport__guide__intro, GhemotocBrand.productName, words.date(records.madeAt)),
            "",
            words.text(Res.string.dataExport__guide__leftOut, contact),
        ),
        // Step 2: the files and folders of this copy.
        listOf(words.text(Res.string.dataExport__guide__filesHeading), "") + words.linesOf(filesIn(records)),
        // Step 3: the parts of data.json.
        listOf(words.text(Res.string.dataExport__guide__partsHeading), "") + words.linesOf(dataParts),
        // Step 4: every group under "tables", then where to ask.
        listOf(words.text(Res.string.dataExport__guide__tablesHeading), "") + groupLines(whole["tables"], words),
        listOf(words.text(Res.string.dataExport__guide__help, contact)),
    )
    return sections.joinToString("\n\n", postfix = "\n") { it.joinToString("\n") }
}

private val dataParts = listOf(
    Res.string.dataExport__guide__parts__format,
    Res.string.dataExport__guide__parts__user_id,
    Res.string.dataExport__guide__parts__account,
    Res.string.dataExport__guide__parts__library,
    Res.string.dataExport__guide__parts__tables,
)

/** Only the kinds of file that are there. */
private fun filesIn(records: OwnRecords): List<StringResource> = buildList {
    add(Res.string.dataExport__guide__files__data)
    if (records.liveStories.isNotEmpty()) {
        add(Res.string.dataExport__guide__files__stories)
        add(Res.string.dataExport__guide__files__plans)
    }
    if (records.library.isNotEmpty()) add(Res.string.dataExport__guide__files__library)
}

private suspend fun FileWords.linesOf(texts: List<StringResource>): List<String> = texts.map { "- ${text(it)}" }

/** "- chapters: Chapters: drafts and published text."; a group with nothing in it says so. */
private suspend fun groupLines(groups: JsonElement?, words: FileWords): List<String> =
    (groups as? JsonObject).orEmpty().map { (name, rows) ->
        // A group newer than this app stands there by its name.
        val meaning = words.named("dataExport__guide__tables__", name)
        val line = if (meaning.isEmpty()) name else "$name: $meaning"
        val isEmpty = rows is JsonArray && rows.isEmpty()
        if (isEmpty) "- $line ${words.text(Res.string.dataExport__guide__empty)}" else "- $line"
    }
