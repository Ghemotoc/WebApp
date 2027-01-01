/*
 * The member's stories in a list beside the editor (S1-E16-33; board D01 for tablets, 28 Dec 2026).
 * Who calls it: WritePanes.
 * What it calls next: WriteViewModel for the stories; WriterLinks for the pages at its foot.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ColumnHead
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__stories
import tech.ghemotoc.ui.resources.common__nav__write
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A longer title ends in "…"; a screen reader still reads the whole of it. */
private const val TITLE_LINES = 2

/**
 * The list.
 *
 * @param open the page beside it, whose story is marked.
 * @param onOpen called with the page of the story the writer tapped.
 * @param closeButton the button that closes the list.
 */
@Composable
internal fun StoryColumn(model: WriteViewModel, open: AppRoute, onOpen: (AppRoute) -> Unit, closeButton: @Composable () -> Unit) {
    val state by model.loader.state.collectAsStateWithLifecycle()
    val isRefreshing by model.loader.isRefreshing.collectAsStateWithLifecycle()
    val canStart = (state as? ScreenState.Ready)?.value?.let { it.off == null } == true
    ListPage(
        Modifier,
        bar = {
            ColumnHead(stringResource(Res.string.common__nav__write)) {
                if (canStart) NewStoryButton(onOpen)
                closeButton()
            }
        },
        pull = PullToRefresh(isRefreshing, model.loader::refresh),
    ) {
        ListPageState(state, stringResource(Res.string.appProfile__stories), model.loader::tryAgain, { WriteSkeleton() }) {
            StoryList(it, open, onOpen)
        }
    }
}

/** The stories, and the writer's other pages at the foot. */
@Composable
private fun StoryList(content: WriteContent, open: AppRoute, onOpen: (AppRoute) -> Unit) {
    val openStory = content.storyOf(open)
    LazyColumn(Modifier.fillMaxSize().selectableGroup(), verticalArrangement = LastAtFoot) {
        items(content.stories, key = { it.slug }) { story ->
            val isOpen = story == openStory
            // The open story keeps the chapter it stands on.
            StoryLine(story, open.takeIf { isOpen }) { if (!isOpen) onOpen(pageOf(story)) }
        }
        item(key = "links") {
            Column(Modifier.padding(horizontal = GhemotocSpace.wide)) {
                HorizontalDivider(Modifier.padding(top = GhemotocSpace.small), color = GhemotocTokens.colors.border)
                WriterLinks(content.deleted)
                PageFoot()
            }
        }
    }
}

/** One story. @param open the page beside the list when it belongs to this story, else null. */
@Composable
private fun StoryLine(story: MyStory, open: AppRoute?, onTap: () -> Unit) {
    val colors = GhemotocTokens.colors
    val lines = if (hasLargeText()) Int.MAX_VALUE else TITLE_LINES
    Column(
        Modifier
            .padding(start = GhemotocSpace.small, end = GhemotocSpace.small, bottom = GhemotocSpace.tiny)
            .fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .background(if (open != null) colors.surfaceBox else Color.Transparent)
            .selectable(selected = open != null, onClick = onTap)
            .heightIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.medium, vertical = GhemotocSpace.small),
        Arrangement.Center,
    ) {
        Text(story.title, style = GhemotocText.titleRow, color = colors.heading, maxLines = lines, overflow = TextOverflow.Ellipsis)
        val facts = if (open == null) factsInList(story) else openFacts(story, open)
        if (facts.isNotEmpty()) FactsText(facts, style = GhemotocText.meta, color = colors.meta)
    }
}

/** "Chapter 4" for the story whose chapter is open. */
@Composable
private fun openFacts(story: MyStory, open: AppRoute): String {
    val chapter = story.chapters.firstOrNull { open is AppRoute.ChapterEditor && it.code == open.chapterCode }
    return if (chapter == null) factsInList(story) else placeNameOf(chapter, story)
}

/** "9 chapters · Completed", "Play · Not published" or "12 poems": a story that simply goes on says nothing about it. */
@Composable
private fun factsInList(story: MyStory): String {
    val goesOn = !story.isCompleted && story.chapters.any { it.stage == ChapterStage.Published }
    return metaLine(storyFacts(story), if (goesOn) null else storyStage(story).text)
}

/** Under each other from the top, and the last one at the foot when the list is shorter than its place. */
private object LastAtFoot : Arrangement.Vertical {
    override fun Density.arrange(totalSize: Int, sizes: IntArray, outPositions: IntArray) {
        var next = 0
        sizes.forEachIndexed { index, size ->
            outPositions[index] = next
            next += size
        }
        if (sizes.isNotEmpty() && next < totalSize) outPositions[sizes.lastIndex] = totalSize - sizes.last()
    }
}
