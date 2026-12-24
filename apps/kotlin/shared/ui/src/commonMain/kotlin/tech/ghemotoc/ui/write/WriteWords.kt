/*
 * The words the Write tab, a story's chapters and the editor share (S1-E16-13).
 * Who calls it: WriteRoot, StoryChaptersScreen, ChapterEditorScreen and CompareVersions.
 * What it calls next: the generated texts, with the chapter names the story page uses.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Composable
import kotlin.time.Clock
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.LONGEST_CHAPTER
import tech.ghemotoc.data.LONGEST_CHAPTER_TITLE
import tech.ghemotoc.data.MyChapter
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.SaveState
import tech.ghemotoc.data.TextProblem
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__dayAndMonth
import tech.ghemotoc.ui.resources.appWrite__notPublished
import tech.ghemotoc.ui.resources.appWrite__note__conflict
import tech.ghemotoc.ui.resources.appWrite__note__gone
import tech.ghemotoc.ui.resources.appWrite__note__notActive
import tech.ghemotoc.ui.resources.appWrite__note__onDevice
import tech.ghemotoc.ui.resources.editor__errors__bodyTooLong
import tech.ghemotoc.ui.resources.editor__errors__saveFailed
import tech.ghemotoc.ui.resources.editor__errors__titleTooLong
import tech.ghemotoc.ui.resources.editor__paper__words
import tech.ghemotoc.ui.resources.editor__saveWord__notSaved
import tech.ghemotoc.ui.resources.editor__saveWord__onDevice
import tech.ghemotoc.ui.resources.editor__saveWord__retrying
import tech.ghemotoc.ui.resources.editor__saveWord__saved
import tech.ghemotoc.ui.resources.editor__saveWord__saving
import tech.ghemotoc.ui.resources.editor__saveWord__unsaved
import tech.ghemotoc.ui.resources.manageChapters__state__draft
import tech.ghemotoc.ui.resources.manageChapters__state__published
import tech.ghemotoc.ui.resources.manageChapters__state__scheduled
import tech.ghemotoc.ui.resources.manageChapters__state__unpublished
import tech.ghemotoc.ui.resources.writing__status__completed
import tech.ghemotoc.ui.resources.writing__status__ongoing
import tech.ghemotoc.ui.signin.monthNames
import tech.ghemotoc.ui.stories.partCount
import tech.ghemotoc.ui.story.categoryName
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.story.interfaceLanguage

/** The kind of a chapter with a number; the others go by a name, such as Prologue. */
internal const val PLAIN_CHAPTER = "chapter"

/** The story category whose chapters are poems. */
private const val POETRY_CATEGORY = "poetry"

/** The layouts made of fields, which only the website's editor has. */
private val fieldLayouts = setOf("recipe", "how_to")

/** Whether a chapter in [layout] can be written in the app. */
internal fun isWrittenHere(layout: String): Boolean = layout !in fieldLayouts

/** The website's address of the pages for a writer. */
internal object WriterPages {
    private const val WRITE = "${GhemotocBrand.siteUrl}/write"

    /** A new story, with its cover and its settings. */
    const val NEW_STORY: String = "$WRITE/new"

    /** The writing guides. */
    const val GUIDES: String = "${GhemotocBrand.siteUrl}/guides"

    /** How the stories are read. */
    const val STATS: String = "$WRITE/stats"

    fun stats(storySlug: String): String = "$STATS/$storySlug"

    fun settings(storySlug: String): String = "$WRITE/s/$storySlug/settings"

    fun chapter(storySlug: String, chapterCode: String): String = "$WRITE/s/$storySlug/c/$chapterCode"

    /** The chapter as readers will see it. */
    fun preview(storySlug: String, chapterCode: String): String = "${chapter(storySlug, chapterCode)}?preview"
}

/** "4. The night porter", "Chapter 4" or "Prologue". */
@Composable
internal fun nameOf(chapter: MyChapter, story: MyStory): String =
    chapterTitle(chapter.kind, story.numberOf(chapter), chapter.title.trim(), story.isPoetry)

/** "Chapter 4", without its title. */
@Composable
internal fun placeNameOf(chapter: MyChapter, story: MyStory): String =
    chapterTitle(chapter.kind, story.numberOf(chapter), title = "", story.isPoetry)

/** The same for the chapter that is open. */
@Composable
internal fun placeNameOf(place: ChapterPlace): String =
    chapterTitle(place.kind, place.number, title = "", isPoetry = place.layout == POEM_LAYOUT)

/** "1,240 words". */
@Composable
internal fun wordsText(count: Int): String =
    pluralStringResource(Res.plurals.editor__paper__words, count, groupedNumber(count, interfaceLanguage()))

/** Whether its parts are poems. */
internal val MyStory.isPoetry: Boolean get() = categorySlug == POETRY_CATEGORY

/** How many chapters or poems are out; before the first one, what kind of story it is. */
@Composable
internal fun storyFacts(story: MyStory): String? {
    val published = story.chapters.count { it.stage == ChapterStage.Published }
    return partCount(published, story.isPoetry) ?: story.categorySlug?.let { categoryName(it) }?.let { stringResource(it) }
}

/** "Not published", "Completed" or "Ongoing", for the end of a story's row. */
@Composable
internal fun storyStage(story: MyStory): RowEnd = RowEnd(
    stringResource(
        when {
            story.chapters.none { it.stage == ChapterStage.Published } -> Res.string.appWrite__notPublished
            story.isCompleted -> Res.string.writing__status__completed
            else -> Res.string.writing__status__ongoing
        },
    ),
)

/** The day a chapter came out, or "Draft", "Scheduled" or "Unpublished", for the end of its row. */
@Composable
internal fun chapterStage(chapter: MyChapter): RowEnd = RowEnd(
    when (chapter.stage) {
        ChapterStage.Draft -> stringResource(Res.string.manageChapters__state__draft)
        ChapterStage.Scheduled -> stringResource(Res.string.manageChapters__state__scheduled)
        ChapterStage.Unpublished -> stringResource(Res.string.manageChapters__state__unpublished)
        ChapterStage.Published ->
            chapter.publishedAt?.let { Instant.parseOrNull(it) }?.let { shortDate(it) }
                ?: stringResource(Res.string.manageChapters__state__published)
    },
)

/** "14 November" this year, "14 November 2025" before. */
@Composable
private fun shortDate(moment: Instant): String {
    val day = dayOf(moment)
    if (day.year != dayOf(Clock.System.now()).year) return longDate(moment)
    return stringResource(Res.string.appWrite__dayAndMonth, day.day.toString(), stringResource(monthNames[day.month - 1]))
}

/** The one or two words in the editor's bar, or null before anything was typed. */
internal fun saveWord(state: SaveState): StringResource? = when (state) {
    SaveState.Idle -> null
    SaveState.Unsaved -> Res.string.editor__saveWord__unsaved
    SaveState.Saving -> Res.string.editor__saveWord__saving
    SaveState.Saved -> Res.string.editor__saveWord__saved
    SaveState.OnDevice, SaveState.NotActive -> Res.string.editor__saveWord__onDevice
    SaveState.Retrying -> Res.string.editor__saveWord__retrying
    is SaveState.Conflict, SaveState.Gone, is SaveState.Invalid -> Res.string.editor__saveWord__notSaved
}

/** The line under the bar when the text isn't in the account, or null. */
@Composable
internal fun saveNote(state: SaveState): String? = when (state) {
    SaveState.OnDevice -> stringResource(Res.string.appWrite__note__onDevice)
    SaveState.NotActive -> stringResource(Res.string.appWrite__note__notActive)
    SaveState.Gone -> stringResource(Res.string.appWrite__note__gone)
    is SaveState.Conflict -> stringResource(Res.string.appWrite__note__conflict)
    is SaveState.Invalid -> when (state.why) {
        TextProblem.TitleTooLong -> stringResource(Res.string.editor__errors__titleTooLong, LONGEST_CHAPTER_TITLE)
        TextProblem.TextTooLong ->
            stringResource(Res.string.editor__errors__bodyTooLong, groupedNumber(LONGEST_CHAPTER, interfaceLanguage()))
        TextProblem.Refused -> stringResource(Res.string.editor__errors__saveFailed)
    }
    SaveState.Idle, SaveState.Unsaved, SaveState.Saving, SaveState.Saved, SaveState.Retrying -> null
}
