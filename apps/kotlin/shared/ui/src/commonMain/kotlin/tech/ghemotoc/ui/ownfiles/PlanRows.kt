/*
 * The Story Atlas of one story as rows, and which of them a file leaves out (S1-E16-41; the
 * website's planForWord.ts and atlasPdfPlan.ts).
 * Who calls it: PlanFile.kt and AtlasFile.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.data.ChapterPersonRow
import tech.ghemotoc.data.ChapterPlanRow
import tech.ghemotoc.data.ChapterSceneRow
import tech.ghemotoc.data.OwnChapterRow
import tech.ghemotoc.data.OwnTables
import tech.ghemotoc.data.PlanActRow
import tech.ghemotoc.data.PlanCharacterRow
import tech.ghemotoc.data.PlanDetailRow
import tech.ghemotoc.data.PlanEntryRow
import tech.ghemotoc.data.PlanEventRow
import tech.ghemotoc.data.PlanGlanceRow
import tech.ghemotoc.data.PlanMarketingRow
import tech.ghemotoc.data.PlanNoteRow
import tech.ghemotoc.data.PlanRelationshipRow
import tech.ghemotoc.data.PlanSectionRow

/** Everything planned for one story. */
internal data class PlanRows(
    val glance: PlanGlanceRow?,
    val acts: List<PlanActRow>,
    val characters: List<PlanCharacterRow>,
    val details: List<PlanDetailRow>,
    val relationships: List<PlanRelationshipRow>,
    val sections: List<PlanSectionRow>,
    val entries: List<PlanEntryRow>,
    val events: List<PlanEventRow>,
    val chapterPlans: List<ChapterPlanRow>,
    val people: List<ChapterPersonRow>,
    val scenes: List<ChapterSceneRow>,
    val notes: List<PlanNoteRow>,
    val marketing: PlanMarketingRow?,
    val chapters: List<OwnChapterRow>,
) {
    /** The plan without what the writer marked as private, and without what hangs on it. */
    fun withoutPrivate(): PlanRows {
        // Step 1: the private items; a private section takes its entries along.
        val openCharacters = characters.filter { !it.isPrivate }
        val openSections = sections.filter { !it.isPrivate }
        val characterIds = openCharacters.map { it.id }.toSet()
        val sectionIds = openSections.map { it.id }.toSet()
        // Step 2: nothing left may name a character that is left out.
        return copy(
            characters = openCharacters,
            relationships = relationships.filter { !it.isPrivate && it.from in characterIds && it.to in characterIds },
            sections = openSections,
            entries = entries.filter { !it.isPrivate && it.sectionId in sectionIds },
            events = events.filter { !it.isPrivate },
            people = people.filter { it.characterId in characterIds },
        )
    }
}

/** The plan of the story [storyId]. */
internal fun OwnTables.planOf(storyId: String) = PlanRows(
    glance = glances.firstOrNull { it.storyId == storyId },
    acts = acts.filter { it.storyId == storyId }.sortedBy { it.position },
    characters = characters.filter { it.storyId == storyId },
    details = details.filter { it.storyId == storyId }.sortedBy { it.position },
    relationships = relationships.filter { it.storyId == storyId },
    sections = sections.filter { it.storyId == storyId },
    entries = entries.filter { it.storyId == storyId },
    events = events.filter { it.storyId == storyId },
    chapterPlans = chapterPlans.filter { it.storyId == storyId },
    people = people.filter { it.storyId == storyId },
    scenes = scenes.filter { it.storyId == storyId },
    notes = notes.filter { it.storyId == storyId },
    marketing = marketing.firstOrNull { it.storyId == storyId },
    chapters = chapters.filter { it.storyId == storyId && it.deletedAt == null },
)
