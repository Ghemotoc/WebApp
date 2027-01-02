/*
 * Deleting a story and bringing it back (S1-E16-35; board D12 of 28 Dec 2026; the website's
 * RecentlyDeleted.tsx).
 * Who calls it: Story settings for the question, Write for the line with Undo and the list, and the
 * pages of a story, which close once it is deleted.
 * What it calls next: OwnStoryRepository.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlin.time.Duration.Companion.days
import kotlin.time.Instant
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DeletedStory
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.NoticeAction
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.writing__deleteStory__confirm
import tech.ghemotoc.ui.resources.writing__deleteStory__deleted
import tech.ghemotoc.ui.resources.writing__deleteStory__dialogAlso
import tech.ghemotoc.ui.resources.writing__deleteStory__dialogBody
import tech.ghemotoc.ui.resources.writing__deleteStory__dialogTitle
import tech.ghemotoc.ui.resources.writing__deleteStory__failed
import tech.ghemotoc.ui.resources.writing__deleteStory__keep
import tech.ghemotoc.ui.resources.writing__deleteStory__titleMismatch
import tech.ghemotoc.ui.resources.writing__deleteStory__typeTitle
import tech.ghemotoc.ui.resources.writing__deleteStory__undo
import tech.ghemotoc.ui.resources.writing__deleteStory__undoFailed
import tech.ghemotoc.ui.resources.writing__recentlyDeleted__deletedWhen
import tech.ghemotoc.ui.resources.writing__recentlyDeleted__goneOnLine
import tech.ghemotoc.ui.resources.writing__recentlyDeleted__heading
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAgo

/** How long a deleted story can come back (the website's Recently deleted). */
private val KEPT_FOR = 30.days

/** The day the story goes for good, or null for a date the app can't read. */
fun DeletedStory.goneOn(): Instant? = Instant.parseOrNull(deletedAt)?.plus(KEPT_FOR)

/** True when the writer typed the story's title; capitals count, spaces around it and phone quotes don't. */
fun isTitleTyped(typed: String, title: String): Boolean = typed.trim().withPlainQuotes() == title.trim().withPlainQuotes()

/** Phones type curly quotes where a title may have straight ones, and the other way round. */
private fun String.withPlainQuotes(): String = replace('’', '\'').replace('‘', '\'').replace('“', '"').replace('”', '"')

/** "Delete …?" The title has to be typed, because the chapters go too. */
@Composable
internal fun DeleteStoryWindow(title: String, model: StorySettingsModel) {
    var typed by rememberSaveable { mutableStateOf("") }
    var wasPressed by rememberSaveable { mutableStateOf(false) }
    val saving by model.saving.collectAsStateWithLifecycle()
    val isTyped = isTitleTyped(typed, title)
    WindowPage(
        stringResource(Res.string.writing__deleteStory__dialogTitle, title),
        model::close,
        buttons = {
            MainButton(
                stringResource(Res.string.writing__deleteStory__confirm),
                {
                    wasPressed = true
                    if (isTyped) model.delete(title)
                },
                isResting = saving == WindowSaving.Busy,
            )
            QuietButton(stringResource(Res.string.writing__deleteStory__keep), model::close)
        },
        problem = stringResource(Res.string.writing__deleteStory__failed).takeIf { saving == WindowSaving.Failed },
    ) {
        WindowText(stringResource(Res.string.writing__deleteStory__dialogBody))
        WindowText(stringResource(Res.string.writing__deleteStory__dialogAlso))
        TextField(
            stringResource(Res.string.writing__deleteStory__typeTitle),
            typed,
            onValueChange = { typed = it },
            problem = stringResource(Res.string.writing__deleteStory__titleMismatch).takeIf { wasPressed && !isTyped },
        )
    }
}

/** Closes a page of [storySlug] once that story was deleted on the page in front of it. */
@Composable
internal fun LeaveWhenDeleted(storySlug: String) {
    val deleted by LocalGhemotocBackend.current.ownStories.justDeleted.collectAsStateWithLifecycle()
    val navigator = LocalAppNavigator.current
    LaunchedEffect(deleted) { if (deleted?.slug == storySlug) navigator.back() }
}

/** "Story deleted …" at the foot of Write, with Undo. */
@Composable
internal fun DeletedNotice(modifier: Modifier) {
    val stories = LocalGhemotocBackend.current.ownStories
    val deleted by stories.justDeleted.collectAsStateWithLifecycle()
    val restore = rememberRestore()
    val story = deleted
    if (story == null) {
        val words = stringResource(Res.string.writing__deleteStory__undoFailed).takeIf { restore.hasFailed }
        Notice(words, restore.failureShown, modifier)
        return
    }
    val day = story.goneOn()?.let { longDate(it) }.orEmpty()
    val undo = NoticeAction(stringResource(Res.string.writing__deleteStory__undo)) {
        stories.deletionShown()
        restore.start(story.slug)
    }
    Notice(stringResource(Res.string.writing__deleteStory__deleted, day), stories::deletionShown, modifier, undo, event = story)
}

/** Brings stories back. @property hasFailed the last one didn't come. */
private class Restore(val hasFailed: Boolean, val isBusy: Boolean, val start: (String) -> Unit, val failureShown: () -> Unit)

@Composable
private fun rememberRestore(): Restore {
    val stories = LocalGhemotocBackend.current.ownStories
    val scope = rememberCoroutineScope()
    var hasFailed by remember { mutableStateOf(false) }
    var isBusy by remember { mutableStateOf(false) }
    val start = { slug: String ->
        if (!isBusy) {
            isBusy = true
            hasFailed = false
            scope.launch {
                hasFailed = stories.restore(slug) !is DataResult.Success
                isBusy = false
            }
        }
    }
    return Restore(hasFailed, isBusy, start) { hasFailed = false }
}

/** "Recently deleted" with how many there are; nothing without a deleted story. */
@Composable
internal fun RecentlyDeletedRow(deleted: List<DeletedStory>) {
    if (deleted.isEmpty()) return
    var isOpen by rememberSaveable { mutableStateOf(false) }
    SettingRow(stringResource(Res.string.writing__recentlyDeleted__heading), { isOpen = true }, value = deleted.size.toString())
    if (isOpen) DeletedWindow(deleted) { isOpen = false }
}

/** The same as a small link, on the page of a member without a story (S1-E16-80). */
@Composable
internal fun RecentlyDeletedLink(deleted: List<DeletedStory>) {
    if (deleted.isEmpty()) return
    var isOpen by rememberSaveable { mutableStateOf(false) }
    LinkButton(stringResource(Res.string.writing__recentlyDeleted__heading), onClick = { isOpen = true })
    if (isOpen) DeletedWindow(deleted) { isOpen = false }
}

/** The deleted stories; each can come back until its day. */
@Composable
private fun DeletedWindow(deleted: List<DeletedStory>, onClose: () -> Unit) {
    val restore = rememberRestore()
    val undo = stringResource(Res.string.writing__deleteStory__undo)
    WindowPage(
        stringResource(Res.string.writing__recentlyDeleted__heading),
        onClose,
        problem = stringResource(Res.string.writing__deleteStory__undoFailed).takeIf { restore.hasFailed },
        buttons = null,
    ) {
        SettingsGroup {
            deleted.forEach { story ->
                row {
                    val ago = timeAgo(story.deletedAt)?.let { stringResource(Res.string.writing__recentlyDeleted__deletedWhen, it) }
                    val gone = story.goneOn()?.let { stringResource(Res.string.writing__recentlyDeleted__goneOnLine, longDate(it)) }
                    ListRow(
                        story.title,
                        metaLine(ago, gone),
                        titleLook(),
                        onOpen = null,
                        after = { LinkButton(undo, { restore.start(story.slug) }) },
                    )
                }
            }
        }
    }
}
