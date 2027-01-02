/*
 * The names and sentences in a plan's file: who is who, which chapter and which act (S1-E16-41;
 * the website's planForWord.ts). A file tells every relationship from its first character.
 * Who calls it: PlanEntries.kt.
 * What it calls next: the wording rules the Atlas pages use (AtlasRules.kt, RelationshipWords.kt).
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.data.AtlasRelationship
import tech.ghemotoc.data.CUSTOM_KIND
import tech.ghemotoc.data.PlanCharacterRow
import tech.ghemotoc.data.PlanRelationshipRow
import tech.ghemotoc.data.wordingFor
import tech.ghemotoc.ui.atlas.COUSIN_SENTENCE
import tech.ghemotoc.ui.atlas.cousinNames
import tech.ghemotoc.ui.atlas.presetName
import tech.ghemotoc.ui.atlas.sentenceOf
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__connections__sentences__cousin_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__custom
import tech.ghemotoc.ui.resources.atlas__storyline__board__actNumber

/** The English name a new plan gives its acts, which other languages replace. */
private val firstActName = Regex("Act (\\d+)")

/** Finds names in [rows]. Someone or something that is gone has the name "". */
internal class PlanWording(private val rows: PlanRows, private val words: FileWords) {
    private val cast: Map<String, PlanCharacterRow> = rows.characters.associateBy { it.id }

    fun nameOf(characterId: String?): String = cast[characterId]?.name.orEmpty()

    /** "Chapter 3: The storm". */
    suspend fun chapterName(chapterId: String?): String {
        val chapter = rows.chapters.firstOrNull { it.id == chapterId } ?: return ""
        return words.chapterName(chapter.position, chapter.draftTitle)
    }

    /** The writer's own name of an act, or "Act 2" in the reader's language. */
    suspend fun actName(actId: String?): String {
        val index = rows.acts.indexOfFirst { it.id == actId }
        if (index == -1) return ""
        val name = rows.acts[index].name.trim()
        val isOwnName = name.isNotEmpty() && !firstActName.matches(name)
        return if (isOwnName) name else words.text(Res.string.atlas__storyline__board__actNumber, index + 1)
    }

    /** The writer's own name of a section, or that of the ready-made one. */
    suspend fun sectionName(sectionId: String): String {
        val section = rows.sections.firstOrNull { it.id == sectionId } ?: return ""
        return section.name.trim().ifEmpty { section.preset?.let { words.text(presetName(it)) }.orEmpty() }
    }

    /** "Ana is Matei's mother". */
    suspend fun sentenceOf(row: PlanRelationshipRow): String {
        val link = row.asLink
        val sentence = wordingFor(link, tellerId = link.from) { cast[it]?.gender }.sentence
        val first = nameOf(link.from)
        val second = nameOf(link.to)
        return when (sentence) {
            CUSTOM_KIND -> words.text(Res.string.atlas__connections__sentences__custom, first, link.customLabel, second)
            COUSIN_SENTENCE -> {
                val which = cousinNames(link).map { words.text(it).trim() }.joinToString(" ")
                words.text(Res.string.atlas__connections__sentences__cousin_of, first, which, second)
            }
            else -> words.text(sentenceOf(sentence), first, second)
        }
    }

    /** The way back of a relationship in the writer's own words, or null without one. */
    suspend fun otherWayOf(row: PlanRelationshipRow): String? {
        if (row.kind != CUSTOM_KIND || row.reverseLabel.isEmpty()) return null
        return words.text(Res.string.atlas__connections__sentences__custom, nameOf(row.to), row.reverseLabel, nameOf(row.from))
    }
}

private val PlanRelationshipRow.asLink: AtlasRelationship
    get() = AtlasRelationship(id, from, to, kind, customLabel, reverseLabel, cousinDegree, cousinRemoved)
