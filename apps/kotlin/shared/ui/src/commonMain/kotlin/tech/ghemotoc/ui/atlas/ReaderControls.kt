/*
 * What readers see of one item of the plan, as rows the writer changes (S1-E16-104, S1-E16-106;
 * ItemVisibilityControls, SheetPartsControls and lib/readerSummary.ts on the website).
 * Who calls it: ReadersPage, CharacterPage, EntryPage, TimelinePage and ReaderWindows.
 * What it calls next: ReaderViewRepository, through the save it is given.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasChapter
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.OwnDetail
import tech.ghemotoc.data.PlanVisibility
import tech.ghemotoc.data.ShowsFrom
import tech.ghemotoc.data.WaitingChapter
import tech.ghemotoc.data.with
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__publicPlan__guard
import tech.ghemotoc.ui.resources.atlas__readers__characters__fromChapter
import tech.ghemotoc.ui.resources.atlas__readers__characters__fromChapterTitled
import tech.ghemotoc.ui.resources.atlas__readers__characters__fromStart
import tech.ghemotoc.ui.resources.atlas__readers__characters__keptPrivate
import tech.ghemotoc.ui.resources.atlas__readers__characters__noParts
import tech.ghemotoc.ui.resources.atlas__readers__item__chapterOption
import tech.ghemotoc.ui.resources.atlas__readers__item__fromStart
import tech.ghemotoc.ui.resources.atlas__readers__item__keepPrivate
import tech.ghemotoc.ui.resources.atlas__readers__item__showFrom
import tech.ghemotoc.ui.resources.atlas__readers__parts__basics
import tech.ghemotoc.ui.resources.atlas__readers__parts__in_the_story
import tech.ghemotoc.ui.resources.atlas__readers__parts__inside
import tech.ghemotoc.ui.resources.atlas__readers__parts__label
import tech.ghemotoc.ui.resources.atlas__readers__parts__look_and_voice
import tech.ghemotoc.ui.resources.atlas__readers__parts__notes
import tech.ghemotoc.ui.story.chapterTitle

/** The database's name for the writer's notes, the one part of a sheet that isn't a ready-made group. */
private const val NOTES = "notes"

/** What the choice "The start" sends: no chapter to wait for. */
private const val FROM_START = ""

/** The parts of a sheet readers can be shown, in the order of the sheet (S1-E17-32). */
private val readerParts: List<Pair<String, StringResource>> = listOf(
    SheetPart.Basics.code to Res.string.atlas__readers__parts__basics,
    SheetPart.LookAndVoice.code to Res.string.atlas__readers__parts__look_and_voice,
    SheetPart.Inside.code to Res.string.atlas__readers__parts__inside,
    SheetPart.InTheStory.code to Res.string.atlas__readers__parts__in_the_story,
    NOTES to Res.string.atlas__readers__parts__notes,
)

/** Saves one change of the page it stands on. */
internal typealias SaveChange = (suspend () -> DataResult<Unit>) -> Unit

/** One item of the plan. @property storySlug the book the writer is in. */
internal class PlanItem(val id: String, val storySlug: String)

/**
 * "Keep private" and, while that is off, "Readers see it from".
 *
 * @param hint when readers see the item at all; null where the window says enough.
 * @param save saves a change and reads the page again.
 * @param canWait false for a section of the story world, which can't wait for a chapter.
 */
@Composable
internal fun VisibilityRows(
    item: PlanItem,
    visibility: PlanVisibility,
    hint: StringResource?,
    save: SaveChange,
    title: String? = null,
    canWait: Boolean = true,
) {
    val readerView = LocalGhemotocBackend.current.readerView
    val isPrivate = visibility.of(item.id).isPrivate
    SettingsGroup(title) {
        row {
            SwitchRow(stringResource(Res.string.atlas__readers__item__keepPrivate), hint?.let { stringResource(it) }, isPrivate, { isOn ->
                save { readerView.setKeptPrivate(item.id, isOn) }
            })
        }
        if (canWait && !isPrivate) {
            row {
                val start = PickChoice(FROM_START, stringResource(Res.string.atlas__readers__item__fromStart))
                val chapters = visibility.chapters.map { PickChoice(it.code, waitingChapterName(it)) }
                val picked = visibility.chapterOf(item.id)?.code ?: FROM_START
                PickRow(stringResource(Res.string.atlas__readers__item__showFrom), listOf(start) + chapters, picked) { code ->
                    save { readerView.setShowFrom(item.id, code, item.storySlug) }
                }
            }
        }
    }
}

/** "Chapter 4: Forty lamps", or only its number while it has no title. */
@Composable
private fun waitingChapterName(chapter: WaitingChapter): String {
    val title = chapter.title.trim()
    if (title.isEmpty()) return chapterTitle(AtlasChapter.NUMBERED, chapter.position, title, isPoetry = false)
    return stringResource(Res.string.atlas__readers__item__chapterOption, chapter.position, title)
}

/** One switch for each part of the character's sheet, the writer's own details last. */
@Composable
internal fun SheetPartRows(characterId: String, details: List<OwnDetail>, visibility: PlanVisibility, save: SaveChange) {
    val readerView = LocalGhemotocBackend.current.readerView
    val open = visibility.partsOf(characterId)
    val parts = readerParts.map { (code, name) -> code to stringResource(name) } + details.filter { !it.isHidden }.map { it.id to it.name }
    SettingsGroup(stringResource(Res.string.atlas__readers__parts__label)) {
        parts.forEach { (code, name) ->
            row {
                SwitchRow(name, hint = null, isOn = code in open, onChange = { isOn ->
                    save { readerView.setSheetParts(characterId, open.with(code, isOn)) }
                })
            }
        }
    }
}

/** "From chapter 4: Forty lamps · Basics", or "Kept private", which wins over everything else. */
@Composable
internal fun readerSummary(characterId: String, details: List<OwnDetail>, visibility: PlanVisibility): String {
    if (visibility.of(characterId).isPrivate) return stringResource(Res.string.atlas__readers__characters__keptPrivate)
    val open = visibility.partsOf(characterId)
    val groups = readerParts.filter { (code, _) -> code in open }.map { (_, name) -> stringResource(name) }
    val own = details.filter { !it.isHidden && it.id in open }.map { it.name }
    val parts = (groups + own).joinToString(", ").ifEmpty { stringResource(Res.string.atlas__readers__characters__noParts) }
    return fromWhere(visibility.chapterOf(characterId)) + FACT_DOT + parts
}

/** "From the start", "From chapter 3" or "From chapter 4: Forty lamps". */
@Composable
private fun fromWhere(chapter: WaitingChapter?): String = when {
    chapter == null -> stringResource(Res.string.atlas__readers__characters__fromStart)
    chapter.title.isBlank() -> stringResource(Res.string.atlas__readers__characters__fromChapter, chapter.position)
    else -> stringResource(Res.string.atlas__readers__characters__fromChapterTitled, chapter.position, chapter.title.trim())
}

/** "Shows from chapter 4: Forty lamps", in the writer's preview; null for an item that waits for nothing. */
@Composable
internal fun guardLine(showsFrom: ShowsFrom?): String? = when {
    showsFrom == null -> null
    showsFrom.title.isBlank() -> stringResource(Res.string.atlas__readers__characters__fromChapter, showsFrom.position)
    else -> stringResource(Res.string.atlas__publicPlan__guard, showsFrom.position, showsFrom.title.trim())
}
