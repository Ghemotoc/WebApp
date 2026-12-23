/*
 * What happens in the story, in the order of its own time (S1-E16-28; board E29).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository; timelineOf() for the order; NewEventWindow.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.RowScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.StoryEvent
import tech.ghemotoc.data.Storyline
import tech.ghemotoc.data.TimelineItem
import tech.ghemotoc.data.chapterNumbers
import tech.ghemotoc.data.timelineOf
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__deleteEvent
import tech.ghemotoc.ui.resources.appAtlas__eventFailed
import tech.ghemotoc.ui.resources.appAtlas__newEvent
import tech.ghemotoc.ui.resources.atlas__publicPlan__timeline__none
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__chapter
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__delete
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__heading
import tech.ghemotoc.ui.resources.manageChapters__cancel
import tech.ghemotoc.ui.theme.GhemotocIcons

/** The page. */
@Composable
internal fun TimelinePage(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-timeline-$storySlug") { AtlasPageModel(backend) { backend.atlas.storyline(storySlug) } }
    var isAdding by rememberSaveable { mutableStateOf(false) }
    var openEventId by rememberSaveable { mutableStateOf<String?>(null) }
    val title = stringResource(Res.string.atlas__storyline__timeline__heading)
    val add = stringResource(Res.string.appAtlas__newEvent)
    AtlasFrame(
        model,
        title,
        title,
        modifier,
        buttons = { IconButton(GhemotocIcons.Plus, add, onClick = { isAdding = true }) },
    ) { storyline ->
        val items = timelineOf(storyline)
        if (items.isEmpty()) {
            StartPage { StartMessage(stringResource(Res.string.atlas__publicPlan__timeline__none)) { MainButton(add, onClick = { isAdding = true }) } }
        } else {
            val numbers = chapterNumbers(storyline.chapters)
            PageList { pageRows(items, key = ::keyOf) { TimelineRow(it, numbers) { event -> openEventId = event.id } } }
        }
        if (isAdding) NewEventWindow(storySlug, model, onClose = { isAdding = false })
        storyline.events.firstOrNull { it.id == openEventId }?.let { event -> EventWindow(event, model) { openEventId = null } }
    }
}

private fun keyOf(item: TimelineItem): String = when (item) {
    is TimelineItem.Event -> item.event.id
    is TimelineItem.Chapter -> item.chapter.code
}

/** An event, or a chapter with its place in time. */
@Composable
private fun TimelineRow(item: TimelineItem, numbers: Map<String, Int>, onOpenEvent: (StoryEvent) -> Unit) = when (item) {
    is TimelineItem.Event -> MomentRow(item.event.title, item.event.description, item.event.displayDate) { onOpenEvent(item.event) }
    is TimelineItem.Chapter -> {
        val navigator = LocalAppNavigator.current
        val chapter = item.chapter
        MomentRow(atlasChapterName(chapter, numbers), stringResource(Res.string.atlas__storyline__timeline__chapter), chapter.worldDate) {
            navigator.open(AppRoute.ChapterEditor(chapter.code))
        }
    }
}

/**
 * What happens, a line about it, and when.
 *
 * @param onOpen null for a row that only tells.
 * @param after what stands after the date.
 */
@Composable
internal fun MomentRow(
    title: String,
    line: String,
    date: String,
    after: @Composable () -> Unit = {},
    onOpen: (() -> Unit)?,
) = ListRow(
    title,
    line.trim().ifEmpty { null },
    titleLook(),
    onOpen,
    end = date.trim().ifEmpty { null }?.let { RowEnd(it) },
    after = after,
)

/** One event in full, with the way to delete it, which asks first. */
@Composable
private fun EventWindow(event: StoryEvent, model: AtlasPageModel<Storyline>, onClosed: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val saving by model.saving.collectAsStateWithLifecycle()
    var isAsking by rememberSaveable { mutableStateOf(false) }
    val delete = stringResource(Res.string.atlas__storyline__timeline__delete)
    if (isAsking) {
        DeleteWindow(
            DeleteWords(stringResource(Res.string.appAtlas__deleteEvent, event.title), delete, stringResource(Res.string.manageChapters__cancel)),
            saving,
            failureWords(saving.failure, Res.string.appAtlas__eventFailed),
            onDelete = { model.save({ atlas.deleteEvent(event.id) }) { onClosed() } },
            onKeep = {
                model.failureSeen()
                isAsking = false
            },
        )
        return
    }
    WindowPage(event.title, onClosed, buttons = { QuietButton(delete, onClick = { isAsking = true }) }) {
        if (event.displayDate.isNotBlank()) MetaText(event.displayDate)
        if (event.description.isNotBlank()) WindowText(event.description)
    }
}
