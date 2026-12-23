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
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.pageRows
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
        bar = { content, _ -> ScreenTopBar(title, subtitle = content?.story?.title) },
        loading = {
            LoadingPlaceholder(pageName = title) {
                repeat(SKELETON_ROWS) {
                    SkeletonBlock(Modifier.fillMaxWidth().padding(top = GhemotocSpace.large).height(GhemotocSize.button))
                }
            }
        },
        page = { content, actions -> ContentsPage(content, onOpen = actions.openChapter) },
    )
}

/**
 * Where the list opens: the row before the chapter being read, so the reader sees what came just
 * before it; the top for a story they haven't started.
 *
 * @return an index in the list, whose first item is the line of facts.
 */
fun firstRowFor(content: StoryPageContent): Int {
    val current = content.story.chapters.indexOfFirst { it.code == content.currentChapterCode }
    return current.coerceAtLeast(0)
}

/** The facts, then every chapter in reading order. */
@Composable
internal fun ContentsPage(content: StoryPageContent, onOpen: (chapterCode: String) -> Unit) {
    val story = content.story
    val list = rememberLazyListState(initialFirstVisibleItemIndex = firstRowFor(content))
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
        // Folding is for the story's page: here every chapter shows.
        val rows = chapterListRows(story.chapters, content.currentChapterCode, isOpen = true)
        pageRows(rows.filterIsInstance<ChapterListRow.One>(), key = { it.chapter.code }) { row ->
            val place = placeInContents(row, content.currentChapterCode)
            if (story.cookbook == null) {
                ChapterRow(row.chapter, story, place, onOpen = { onOpen(row.chapter.code) })
            } else {
                CookbookRow(row.chapter, content, place == ChapterPlace.HERE, hasLine = false, onOpen = { onOpen(row.chapter.code) })
            }
        }
    }
}

/** The reader's own chapter is marked here, so that they find it in a long list. */
private fun placeInContents(row: ChapterListRow.One, currentCode: String?): ChapterPlace = when {
    row.chapter.code == currentCode -> ChapterPlace.HERE
    row.isRead -> ChapterPlace.READ
    else -> ChapterPlace.AHEAD
}
