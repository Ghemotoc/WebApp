/*
 * A story's plan from the Story Atlas as a file for its writer (S1-E16-41; the website's
 * src/features/data-export/lib/planForWord.ts). The words are the Atlas's own, so the file reads
 * like the pages.
 * Who calls it: DataCopyMaker for the whole plan, AtlasFile.kt for the parts the writer picked.
 * What it calls next: PlanEntries.kt for what stands in each part.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.data.OwnRecords
import tech.ghemotoc.data.OwnStoryRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__bible__heading
import tech.ghemotoc.ui.resources.atlas__characters__heading
import tech.ghemotoc.ui.resources.atlas__connections__heading
import tech.ghemotoc.ui.resources.atlas__ideas__heading
import tech.ghemotoc.ui.resources.atlas__marketing__heading
import tech.ghemotoc.ui.resources.atlas__nav__glance
import tech.ghemotoc.ui.resources.atlas__storyline__heading
import tech.ghemotoc.ui.resources.dataExport__plan__chapterPlans
import tech.ghemotoc.ui.resources.dataExport__plan__empty
import tech.ghemotoc.ui.resources.dataExport__plan__title
import tech.ghemotoc.ui.resources.dataExport__word__byLine
import tech.ghemotoc.ui.resources.dataExport__word__userId

/** The parts of a plan, in the Atlas's order. */
internal enum class PlanPart { GLANCE, CHARACTERS, RELATIONSHIPS, WORLD, STORYLINE, CHAPTER_PLANS, NOTES, MARKETING }

/** The whole plan of one story, for the member's own copy of their data. */
suspend fun planFile(story: OwnStoryRow, records: OwnRecords, words: FileWords): OwnFile {
    val entries = PlanEntries(records.tables.planOf(story.id), words, words.mediaFor(cards = emptyList()))
    return OwnFile(
        title = words.text(Res.string.dataExport__plan__title, story.title),
        writerName = records.writerName,
        byLine = words.text(Res.string.dataExport__word__byLine, records.writerName),
        details = filled(words.text(Res.string.dataExport__word__userId) to records.userId),
        languageCode = story.languageCode,
        changedAt = story.updatedAt,
        parts = PlanPart.entries.mapNotNull { planPart(it, entries, words) },
        note = words.text(Res.string.dataExport__plan__empty),
    )
}

/** One part under its heading, or null when nothing is planned there. */
internal suspend fun planPart(part: PlanPart, entries: PlanEntries, words: FileWords): OwnPart? {
    val heading = when (part) {
        PlanPart.GLANCE -> Res.string.atlas__nav__glance
        PlanPart.CHARACTERS -> Res.string.atlas__characters__heading
        PlanPart.RELATIONSHIPS -> Res.string.atlas__connections__heading
        PlanPart.WORLD -> Res.string.atlas__bible__heading
        PlanPart.STORYLINE -> Res.string.atlas__storyline__heading
        PlanPart.CHAPTER_PLANS -> Res.string.dataExport__plan__chapterPlans
        PlanPart.NOTES -> Res.string.atlas__ideas__heading
        PlanPart.MARKETING -> Res.string.atlas__marketing__heading
    }
    val blocks = when (part) {
        PlanPart.GLANCE -> entries.glance()
        PlanPart.CHARACTERS -> entries.characters()
        PlanPart.RELATIONSHIPS -> entries.relationships()
        PlanPart.WORLD -> entries.world()
        PlanPart.STORYLINE -> entries.storyline()
        PlanPart.CHAPTER_PLANS -> entries.chapterPlans()
        PlanPart.NOTES -> entries.notes()
        PlanPart.MARKETING -> entries.marketing()
    }
    return if (blocks.isEmpty()) null else OwnPart(words.text(heading), facts = null, blocks = blocks)
}
