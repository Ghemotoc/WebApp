/*
 * One chapter as a row: its name and when it came out (APPS-HUB-2; boards B01 and B22).
 * Who calls it: StoryChapters on the story's page, ContentsScreen for the whole list.
 * What it calls next: the reader, through onOpen.
 */
package tech.ghemotoc.ui.story

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__contents__youAreHere
import tech.ghemotoc.ui.resources.reading__reader__minutesLeft
import tech.ghemotoc.ui.resources.reading__storyPage__chapterRead
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocText

/** Where a chapter stands for the reader. */
enum class ChapterPlace {
    /** Before the chapter they are at. */
    READ,

    /** The chapter they are at. */
    HERE,

    /** After it, or before they started the story. */
    AHEAD,
}

/**
 * The row. A draft or scheduled chapter, which only its writer sees, can't be opened here.
 *
 * @param place where it stands for the reader.
 * @param minutesLeft what is left of the chapter they are at; null when that isn't known.
 * @param line what stands under a recipe's name, such as its diet.
 * @param end the row's end; a cookbook puts the recipe's time there.
 */
@Composable
internal fun ChapterRow(
    chapter: StoryPageChapterAnswer,
    story: StoryPageAnswer,
    place: ChapterPlace,
    onOpen: () -> Unit,
    minutesLeft: Int? = null,
    line: String? = null,
    end: RowEnd? = chapterEnd(chapter, place, minutesLeft),
) {
    val isOut = chapter.status == StoryPageChapterAnswer.Status.PUBLISHED
    RowTo(AppRoute.Chapter(story.slug, chapter.code)) {
        ListRow(
            chapterTitle(chapter, story.isPoetry),
            line = line,
            look = titleLook(GhemotocText.titleRow.inLanguage(story.languageCode)),
            onOpen = if (isOut) onOpen else null,
            modifier = Modifier.semantics(mergeDescendants = true) { if (place == ChapterPlace.HERE) selected = true },
            end = end,
        )
    }
}

/**
 * "2 min left", "Read", "Draft", "Scheduled" or when it came out; the whole of it for screen readers.
 * The chapter the reader is at says "You are here" where its minutes aren't known (S1-E16-50).
 */
@Composable
internal fun chapterEnd(chapter: StoryPageChapterAnswer, place: ChapterPlace, minutesLeft: Int? = null): RowEnd? {
    val facts = chapterFacts(chapter)
    if (chapter.status != StoryPageChapterAnswer.Status.PUBLISHED) return RowEnd(facts)
    val word = when (place) {
        ChapterPlace.READ -> stringResource(Res.string.reading__storyPage__chapterRead)
        ChapterPlace.HERE -> return endHere(minutesLeft, facts)
        ChapterPlace.AHEAD -> return timeAtEnd(chapter.publishedAt) { facts }
    }
    return RowEnd(word, spoken = metaLine(word, facts))
}

/** "2 min left" for the eye; a screen reader also hears that the reader is here. */
@Composable
private fun endHere(minutesLeft: Int?, facts: String): RowEnd {
    val here = stringResource(Res.string.reading__contents__youAreHere)
    val left = minutesLeft?.let { pluralStringResource(Res.plurals.reading__reader__minutesLeft, it, it) }
    return RowEnd(left ?: here, spoken = if (left == null) metaLine(here, facts) else metaLine(here, left, facts))
}
