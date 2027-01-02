/*
 * A story's contents: every chapter, opening at the one being read (APPS-HUB-2; S1-E16-18c;
 * board B22).
 * Who calls it: RouteScreen, for AppRoute.StoryContents.
 * What it calls next: StoryFrame for the story; the reader through a row.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__contents__title
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How many grey rows fill a phone. */
private const val SKELETON_ROWS = 6

/** Contents, with the story's title under its own. */
@Composable
fun ContentsScreen(storySlug: String, modifier: Modifier = Modifier) {
    val title = stringResource(Res.string.reading__contents__title)
    StoryFrame(
        storySlug,
        modifier,
        bar = { content, _ ->
            StatusBarStrip()
            ScreenTopBar(title, subtitle = content?.story?.title)
        },
        loading = {
            LoadingPlaceholder(pageName = title) {
                repeat(SKELETON_ROWS) {
                    SkeletonBlock(Modifier.fillMaxWidth().padding(top = GhemotocSpace.large).height(GhemotocSize.button))
                }
            }
        },
        page = { content, actions, _ -> ContentsPage(content, onOpen = actions.openChapter) },
    )
}

/**
 * Where the list opens: the row before the chapter being read, so the reader sees what came just
 * before it; the top for a story they haven't started.
 *
 * @return an index in the list, whose first item is the line of facts.
 */
fun firstRowFor(content: StoryPageContent): Int {
    val current = contentsEntries(content.partRows(), content.missing)
        .indexOfFirst { it is ContentsEntry.Part && it.row.chapter.code == content.currentChapterCode }
    return current.coerceAtLeast(0)
}

/** The facts, then every chapter in reading order. */
@Composable
internal fun ContentsPage(content: StoryPageContent, onOpen: (chapterCode: String) -> Unit) {
    val story = content.story
    val list = rememberLazyListState(initialFirstVisibleItemIndex = firstRowFor(content))
    var parts by rememberSaveable(story.slug, stateSaver = PartsShownSaver) { mutableStateOf(PartsShown()) }
    PageList(list) {
        item(key = "facts") {
            PageSection {
                FactsText(
                    metaLine(chapterCountLine(story), wordCountLine(story), stringResource(statusName(story.completionStatus))),
                    style = GhemotocText.meta,
                    color = GhemotocTokens.colors.meta,
                )
            }
        }
        // Folding is for the story's page: here every chapter shows, and only missing parts fold.
        if (content.missing.isNotEmpty()) {
            val entries = contentsEntries(content.partRows(), content.missing, parts.openRuns)
            partRows(entries, content, onOpenRun = { parts = parts.copy(openRuns = parts.openRuns + it) }, onOpen)
            return@PageList
        }
        pageRows(content.partRows(), key = { it.chapter.code }) { row ->
            val place = content.placeOf(row)
            if (story.cookbook == null) {
                ChapterRow(row.chapter, story, place, onOpen = { onOpen(row.chapter.code) }, content.minutesLeftHere)
            } else {
                CookbookRow(row.chapter, content, place == ChapterPlace.HERE, hasLine = false, onOpen = { onOpen(row.chapter.code) })
            }
        }
    }
}

/**
 * Where a chapter stands for the reader, whose own chapter is marked, so that they find it in a long
 * list. Once the newest chapter is read to its end it is a read chapter like the others.
 */
fun StoryPageContent.placeOf(row: ChapterListRow.One): ChapterPlace {
    val current = library?.place?.let { continueTarget(it) }
    val isHere = row.chapter.code == current?.chapterCode
    return when {
        isHere && current?.percentRead != ALL_READ -> ChapterPlace.HERE
        isHere || row.isRead -> ChapterPlace.READ
        else -> ChapterPlace.AHEAD
    }
}

/** The percent of a chapter read to its end. */
private const val ALL_READ = 100
