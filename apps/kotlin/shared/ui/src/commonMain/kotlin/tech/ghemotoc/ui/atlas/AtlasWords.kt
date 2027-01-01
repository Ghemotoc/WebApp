/*
 * Words the Story Atlas puts together from what the database holds (S1-E16-28).
 * Who calls it: the pages in ui/atlas, ui/storyworld and ui/series.
 * What it calls next: the app texts.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasChapter
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__actHeading
import tech.ghemotoc.ui.resources.atlas__bible__heading
import tech.ghemotoc.ui.resources.atlas__bible__presets__cosmology
import tech.ghemotoc.ui.resources.atlas__bible__presets__factions
import tech.ghemotoc.ui.resources.atlas__bible__presets__forms
import tech.ghemotoc.ui.resources.atlas__bible__presets__glossary
import tech.ghemotoc.ui.resources.atlas__bible__presets__history
import tech.ghemotoc.ui.resources.atlas__bible__presets__images
import tech.ghemotoc.ui.resources.atlas__bible__presets__magic
import tech.ghemotoc.ui.resources.atlas__bible__presets__people_places
import tech.ghemotoc.ui.resources.atlas__bible__presets__premise
import tech.ghemotoc.ui.resources.atlas__bible__presets__sources
import tech.ghemotoc.ui.resources.atlas__bible__presets__themes
import tech.ghemotoc.ui.resources.atlas__bible__presets__world
import tech.ghemotoc.ui.resources.atlas__characters__role__antagonist
import tech.ghemotoc.ui.resources.atlas__characters__role__deuteragonist
import tech.ghemotoc.ui.resources.atlas__characters__role__mentioned
import tech.ghemotoc.ui.resources.atlas__characters__role__minor
import tech.ghemotoc.ui.resources.atlas__characters__role__protagonist
import tech.ghemotoc.ui.resources.atlas__characters__role__supporting
import tech.ghemotoc.ui.resources.atlas__storyline__board__actNumber
import tech.ghemotoc.ui.resources.manageChapters__state__draft
import tech.ghemotoc.ui.resources.manageChapters__state__published
import tech.ghemotoc.ui.resources.manageChapters__state__scheduled
import tech.ghemotoc.ui.story.chapterTitle

/** The category whose chapters are poems. */
internal const val POETRY = "poetry"

/** A name between double brackets, which the website draws as a link. */
private val crossLink = Regex("\\[\\[([^\\[\\]\\n]{1,200})]]")

/** Marks at the start of a line of Markdown, and those around bold and italic words. */
private val lineMarks = Regex("^(#{1,6}|[-*+>]|\\d+[.)])\\s+")
private val wordMarks = Regex("[*_`]")

/** [text] with every linked name as plain words. */
internal fun withoutLinkMarks(text: String): String = crossLink.replace(text) { it.groupValues[1].trim() }

/** The first line of [text] without its marks, for the row of an entry; null when there is none. */
fun firstLineOf(text: String): String? =
    withoutLinkMarks(text).lineSequence()
        .map { it.trim().replace(lineMarks, "").replace(wordMarks, "").trim() }
        .firstOrNull { it.isNotEmpty() }

/** A section's name: the writer's own, or that of the ready-made one. */
@Composable
internal fun sectionName(preset: String?, name: String?): String =
    name?.trim()?.takeIf { it.isNotEmpty() } ?: stringResource(presetName(preset))

/** The name of a ready-made section, by its key in the database. */
internal fun presetName(preset: String?): StringResource = when (preset) {
    "premise" -> Res.string.atlas__bible__presets__premise
    "world" -> Res.string.atlas__bible__presets__world
    "magic" -> Res.string.atlas__bible__presets__magic
    "cosmology" -> Res.string.atlas__bible__presets__cosmology
    "factions" -> Res.string.atlas__bible__presets__factions
    "history" -> Res.string.atlas__bible__presets__history
    "glossary" -> Res.string.atlas__bible__presets__glossary
    "themes" -> Res.string.atlas__bible__presets__themes
    "images" -> Res.string.atlas__bible__presets__images
    "forms" -> Res.string.atlas__bible__presets__forms
    "people_places" -> Res.string.atlas__bible__presets__people_places
    "sources" -> Res.string.atlas__bible__presets__sources
    else -> Res.string.atlas__bible__heading
}

/** The roles a character can have, in the website's order. */
internal val characterRoles = listOf("protagonist", "deuteragonist", "antagonist", "supporting", "minor", "mentioned")

/** "Protagonist"; "" for a role this version doesn't know. */
@Composable
internal fun roleName(role: String): String = when (role) {
    "protagonist" -> stringResource(Res.string.atlas__characters__role__protagonist)
    "deuteragonist" -> stringResource(Res.string.atlas__characters__role__deuteragonist)
    "antagonist" -> stringResource(Res.string.atlas__characters__role__antagonist)
    "supporting" -> stringResource(Res.string.atlas__characters__role__supporting)
    "minor" -> stringResource(Res.string.atlas__characters__role__minor)
    "mentioned" -> stringResource(Res.string.atlas__characters__role__mentioned)
    else -> ""
}

/** The line under a character's name: their own words, or their role. */
@Composable
internal fun characterLine(character: AtlasCharacter): String = character.summary ?: roleName(character.role)

/** "1. Block C", "Chapter 3" or "Prologue". @param numbers from chapterNumbers(). */
@Composable
internal fun atlasChapterName(chapter: AtlasChapter, numbers: Map<String, Int>, isPoetry: Boolean = false): String =
    chapterTitle(chapter.kind, numbers[chapter.code] ?: chapter.position, chapter.title.trim(), isPoetry)

/** "Published", "Scheduled" or "Draft". */
@Composable
internal fun chapterStatusName(status: String): String = stringResource(
    when (status) {
        "published" -> Res.string.manageChapters__state__published
        "scheduled" -> Res.string.manageChapters__state__scheduled
        else -> Res.string.manageChapters__state__draft
    },
)

/** "Act 1. The lift that waits"; a name that already starts with "Act 1" stands alone. */
@Composable
internal fun actHeading(number: Int, name: String): String {
    val plain = stringResource(Res.string.atlas__storyline__board__actNumber, number)
    return if (name.startsWith(plain, ignoreCase = true)) name else stringResource(Res.string.appAtlas__actHeading, number, name)
}
