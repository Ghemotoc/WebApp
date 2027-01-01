/*
 * What stands in each part of a plan's file: a name as a heading, short lines and the writer's own
 * text (S1-E16-41; the website's planForWord.ts).
 * Who calls it: planPart() in PlanFile.kt.
 * What it calls next: PlanWording.kt for sentences and names, chapterBlocks() for longer text.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.data.ChapterPlanRow
import tech.ghemotoc.data.PlanCharacterRow
import tech.ghemotoc.data.PlanEntryRow
import tech.ghemotoc.data.PlanMarketingRow
import tech.ghemotoc.ui.atlas.basics
import tech.ghemotoc.ui.atlas.inTheStory
import tech.ghemotoc.ui.atlas.inside
import tech.ghemotoc.ui.atlas.lookAndVoice
import tech.ghemotoc.ui.atlas.summaryLine
import tech.ghemotoc.ui.atlas.withoutLinkMarks
import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookChapterSource
import tech.ghemotoc.ui.bookfile.BookLayout
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.ChapterMedia
import tech.ghemotoc.ui.bookfile.chapterBlocks
import tech.ghemotoc.ui.profile.initialsOf
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__bible__entry__section
import tech.ghemotoc.ui.resources.atlas__bible__entry__tags
import tech.ghemotoc.ui.resources.atlas__chapterPlan__act
import tech.ghemotoc.ui.resources.atlas__chapterPlan__kind
import tech.ghemotoc.ui.resources.atlas__chapterPlan__location
import tech.ghemotoc.ui.resources.atlas__chapterPlan__narrator
import tech.ghemotoc.ui.resources.atlas__chapterPlan__pov
import tech.ghemotoc.ui.resources.atlas__chapterPlan__present
import tech.ghemotoc.ui.resources.atlas__chapterPlan__status
import tech.ghemotoc.ui.resources.atlas__chapterPlan__wordTarget
import tech.ghemotoc.ui.resources.atlas__chapterPlan__worldDate
import tech.ghemotoc.ui.resources.atlas__characters__firstAppearance
import tech.ghemotoc.ui.resources.atlas__characters__genderLabel
import tech.ghemotoc.ui.resources.atlas__characters__roleLabel
import tech.ghemotoc.ui.resources.atlas__connections__otherWay
import tech.ghemotoc.ui.resources.atlas__details__logline
import tech.ghemotoc.ui.resources.atlas__details__publishingRoute
import tech.ghemotoc.ui.resources.atlas__details__seriesName
import tech.ghemotoc.ui.resources.atlas__details__wordTarget
import tech.ghemotoc.ui.resources.atlas__details__writingStatus
import tech.ghemotoc.ui.resources.atlas__ideas__outcome
import tech.ghemotoc.ui.resources.atlas__linked__heading
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__displayDate
import tech.ghemotoc.ui.resources.dataExport__plan__done
import tech.ghemotoc.ui.resources.dataExport__plan__scene

/** The marketing notes, in the page's order, by their names in the database. */
private val marketingFields: List<Pair<String, (PlanMarketingRow) -> String>> = listOf(
    "back_cover_blurb" to { it.backCoverBlurb },
    "comparable_titles" to { it.comparableTitles },
    "hooks_keywords" to { it.hooksKeywords },
    "query_pitch" to { it.queryPitch },
    "launch_notes" to { it.launchNotes },
)

/**
 * Writes the parts of one plan.
 *
 * @param rows what the parts list.
 * @param cast every character that may be named, when [rows] lists only some of them.
 */
internal class PlanEntries(
    private val rows: PlanRows,
    private val words: FileWords,
    private val media: ChapterMedia,
    cast: PlanRows = rows,
) {
    private val wording = PlanWording(cast, words)

    /** The story in a few lines. */
    suspend fun glance(): List<BookBlock> {
        val glance = rows.glance ?: return emptyList()
        return linesOf(
            filled(
                words.text(Res.string.atlas__details__logline) to glance.logline,
                words.text(Res.string.atlas__details__seriesName) to glance.seriesName,
                words.text(Res.string.atlas__details__wordTarget) to glance.wordTarget?.let(words::number),
                words.text(Res.string.atlas__details__writingStatus) to words.named("atlas__writingStatus__", glance.writingStatus),
                words.text(Res.string.atlas__details__publishingRoute) to words.named("atlas__publishingRoute__", glance.publishingRoute),
                words.text(Res.string.atlas__linked__heading) to
                    listOf(glance.linkLabel, glance.linkAddress).filter { it.isNotEmpty() }.joinToString(": "),
            ),
        )
    }

    /** Each character beside their picture, by name. */
    suspend fun characters(): List<BookBlock> =
        rows.characters.sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.name }).flatMap { character ->
            val name = withoutLinkMarks(character.name)
            listOf(BookBlock.Face(name, character.id, initialsOf(name))) + linesOf(characterDetails(character))
        }

    /** The character's sheet in the page's order, then the writer's own details. */
    private suspend fun characterDetails(character: PlanCharacterRow): List<OwnDetail> {
        val sheet = (listOf(summaryLine) + basics + lookAndVoice + inside + inTheStory)
            .map { words.text(it.name) to character.sheet[it.field] }
        return filled(
            words.text(Res.string.atlas__characters__roleLabel) to words.named("atlas__characters__role__", character.role),
            words.text(Res.string.atlas__characters__genderLabel) to
                character.gender?.let { words.named("atlas__characters__gender__", it) },
            *sheet.toTypedArray(),
            *rows.details.map { it.name to character.ownValues[it.id] }.toTypedArray(),
            words.text(Res.string.atlas__characters__firstAppearance) to wording.chapterName(character.firstChapterId),
        )
    }

    /** Each relationship as a sentence, with the writer's note. */
    suspend fun relationships(): List<BookBlock> = rows.relationships.flatMap { link ->
        val otherWay = wording.otherWayOf(link)
        val lines = if (otherWay == null) emptyList() else filled(words.text(Res.string.atlas__connections__otherWay) to otherWay)
        listOf(heading(wording.sentenceOf(link))) + linesOf(lines) + textOf(link.note)
    }

    /** The story world, section by section, then by title. */
    suspend fun world(): List<BookBlock> {
        val places = rows.sections.associate { it.id to it.position }
        val sorted = rows.entries.sortedWith(
            compareBy<PlanEntryRow> { places[it.sectionId] ?: 0 }.thenBy(String.CASE_INSENSITIVE_ORDER) { it.title },
        )
        return sorted.flatMap { entry ->
            val lines = filled(
                words.text(Res.string.atlas__bible__entry__section) to wording.sectionName(entry.sectionId),
                words.text(Res.string.atlas__bible__entry__tags) to entry.tags.joinToString(", "),
            )
            listOf(heading(entry.title)) + linesOf(lines) + textOf(entry.body)
        }
    }

    /** The events of the timeline, earliest first. */
    suspend fun storyline(): List<BookBlock> = rows.events.sortedBy { it.sortValue }.flatMap { event ->
        val lines = filled(words.text(Res.string.atlas__storyline__timeline__add__displayDate) to event.shownDate)
        listOf(heading(event.title)) + linesOf(lines) + textOf(event.description)
    }

    /** The plan of each chapter that is still there. */
    suspend fun chapterPlans(): List<BookBlock> {
        val places = rows.chapters.associate { it.id to it.position }
        val plans = rows.chapterPlans.filter { it.chapterId in places }.sortedBy { places.getValue(it.chapterId) }
        return plans.flatMap { plan ->
            listOf(heading(wording.chapterName(plan.chapterId))) +
                linesOf(chapterDetails(plan) + scenesOf(plan.chapterId)) + textOf(plan.summary)
        }
    }

    private suspend fun chapterDetails(plan: ChapterPlanRow): List<OwnDetail> {
        val teller =
            if (plan.isToldByNarrator) words.text(Res.string.atlas__chapterPlan__narrator) else wording.nameOf(plan.tellerId)
        val present = rows.people.filter { it.chapterId == plan.chapterId }
            .map { wording.nameOf(it.characterId) }.filter { it.isNotEmpty() }
        return filled(
            words.text(Res.string.atlas__chapterPlan__kind) to words.named("atlas__chapterPlan__kinds__", plan.kind),
            words.text(Res.string.atlas__chapterPlan__status) to words.named("atlas__chapterPlan__statuses__", plan.status),
            words.text(Res.string.atlas__chapterPlan__pov) to teller,
            words.text(Res.string.atlas__chapterPlan__act) to wording.actName(plan.actId),
            words.text(Res.string.atlas__chapterPlan__wordTarget) to plan.wordTarget?.let(words::number),
            words.text(Res.string.atlas__chapterPlan__worldDate) to plan.worldDate,
            words.text(Res.string.atlas__chapterPlan__location) to plan.location,
            words.text(Res.string.atlas__chapterPlan__present) to present.joinToString(", "),
        )
    }

    /** "Scene 1: The storm · Drafting · What happens". */
    private suspend fun scenesOf(chapterId: String): List<OwnDetail> =
        rows.scenes.filter { it.chapterId == chapterId }.sortedBy { it.position }.map { scene ->
            val parts = listOf(scene.title, words.named("atlas__chapterPlan__statuses__", scene.status), scene.summary)
            OwnDetail(words.text(Res.string.dataExport__plan__scene, scene.position), parts.filter { it.isNotBlank() }.joinToString(" · "))
        }

    /** The writer's questions and ideas, oldest first. */
    suspend fun notes(): List<BookBlock> = rows.notes.sortedBy { it.createdAt }.flatMap { note ->
        val lines = filled(
            words.text(Res.string.atlas__ideas__outcome) to note.outcome,
            words.text(Res.string.dataExport__plan__done) to note.doneAt?.let { words.date(it) },
        )
        listOf(heading(words.named("atlas__ideas__kinds__", note.kind))) + linesOf(lines) + textOf(note.body)
    }

    /** The marketing notes the writer filled in. */
    suspend fun marketing(): List<BookBlock> {
        val marketing = rows.marketing ?: return emptyList()
        return marketingFields.filter { (_, valueOf) -> valueOf(marketing).isNotBlank() }.flatMap { (field, valueOf) ->
            listOf(heading(words.named("atlas__marketing__fields__", field))) + textOf(valueOf(marketing))
        }
    }

    private fun heading(name: String) =
        BookBlock.Heading(level = 2, isCentred = false, runs = listOf(BookRun(withoutLinkMarks(name))))

    private fun linesOf(details: List<OwnDetail>): List<BookBlock> =
        details.map { it.copy(value = withoutLinkMarks(it.value)).asLine }

    /** The writer's longer text, with its bold words, lists and footnotes. */
    private fun textOf(markdown: String): List<BookBlock> {
        if (markdown.isBlank()) return emptyList()
        return chapterBlocks(BookChapterSource("", number = null, title = "", withoutLinkMarks(markdown), BookLayout.PROSE), media)
    }
}
