/*
 * One of the member's stories with its chapters, to write in (S1-E16-13; boards D03 and D18 of
 * 23 Dec 2026).
 * Who calls it: RouteScreen for AppRoute.StoryChapters; WritePanes for a story without a chapter,
 * beside the stories.
 * What it calls next: WriteViewModel; the routes ChapterEditor and StorySettings; ChapterMenu; the
 * website for stats.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.MyChapter
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.WritingOff
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.LocalBarLead
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.ownstory.word
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__series__title
import tech.ghemotoc.ui.resources.appWrite__earlierChapters
import tech.ghemotoc.ui.resources.appWrite__earlierPoems
import tech.ghemotoc.ui.resources.appWrite__noPoems
import tech.ghemotoc.ui.resources.appWrite__poems
import tech.ghemotoc.ui.resources.atlas__home__heading
import tech.ghemotoc.ui.resources.editor__errors__createFailed
import tech.ghemotoc.ui.resources.manageChapters__newChapter
import tech.ghemotoc.ui.resources.manageChapters__newPoem
import tech.ghemotoc.ui.resources.manageChapters__noChapters
import tech.ghemotoc.ui.resources.sharing__dialog__copied
import tech.ghemotoc.ui.resources.storyStats__title
import tech.ghemotoc.ui.resources.writing__storyCard__chapters
import tech.ghemotoc.ui.resources.writing__storyCard__settings
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How many chapters a longer book opens on. */
private const val NEWEST_CHAPTERS = 6

/**
 * The page.
 *
 * @param storySlug which story.
 * @param modifier size and padding from the frame.
 */
@Composable
fun StoryChaptersScreen(storySlug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "story-chapters") { WriteViewModel(backend) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val content = (state as? ScreenState.Ready)?.value
    val shown = content?.storyNamed(storySlug)
    val canAdd = content?.off == null
    val bar: @Composable () -> Unit = {
        // On iPhone Apple's own bar has Back, so an empty bar here would only take room.
        if (shown != null || LocalDrawsBackButton.current || LocalBarLead.current != null) {
            ScreenTopBar(shown?.title, buttons = { if (shown != null && canAdd) NewChapterButton(shown, model) })
        }
    }
    WithChapterNotice(model, modifier) {
        ListPage(Modifier, bar) {
            ListPageState(state, stringResource(Res.string.writing__storyCard__chapters), model.loader::tryAgain, { WriteSkeleton() }) {
                val story = it.storyNamed(storySlug)
                // Without the story: deleted on another device meanwhile.
                if (story == null) {
                    StartPage { CouldNotLoad(DataProblem.NotFound, failedTries = 0, model.loader::tryAgain) }
                } else {
                    ChaptersPage(story, it.off, model)
                }
            }
        }
    }
}

/** The page with a line over its foot: "Link copied.", or why a chapter didn't change. */
@Composable
internal fun WithChapterNotice(model: WriteViewModel, modifier: Modifier, page: @Composable () -> Unit) {
    val notice by model.notice.collectAsStateWithLifecycle()
    val words = when (val said = notice) {
        null -> null
        ChapterNotice.LinkCopied -> Res.string.sharing__dialog__copied
        is ChapterNotice.Refused -> wordsFor(said.answer)
    }
    Box(modifier) {
        page()
        Notice(words?.let { stringResource(it) }, model::noticeShown, Modifier.align(Alignment.BottomCenter), event = notice)
    }
}

/** The story's chapters, under the reason when writing is off. */
@Composable
private fun ChaptersPage(story: MyStory, off: WritingOff?, model: WriteViewModel) {
    val chapters = rememberChapterList(story, model, canWrite = off == null)
    PageList {
        if (off != null) {
            item(key = "off") { 
                PageSection(top = GhemotocSpace.huge) {
                    WritingOffMessage(off, Modifier.padding(bottom = GhemotocSpace.small), model.loader::reloadAfterChange)
                }
            }
        }
        chaptersOf(chapters)
    }
}

private fun WriteContent.storyNamed(slug: String): MyStory? = stories.firstOrNull { it.slug == slug }

/** The plus that adds a chapter or a poem and opens it; without a chapter the page has a button for it. */
@Composable
private fun NewChapterButton(story: MyStory, model: WriteViewModel) {
    if (story.chapters.isEmpty()) return
    val adding by model.newChapter.collectAsStateWithLifecycle()
    IconButton(
        GhemotocIcons.Plus,
        newChapterText(story),
        onClick = { model.addChapter(story.slug) },
        isResting = adding == NewChapter.Making,
    )
}

/** "New chapter" or "New poem". */
@Composable
private fun newChapterText(story: MyStory): String =
    stringResource(if (story.isPoetry) Res.string.manageChapters__newPoem else Res.string.manageChapters__newChapter)

/**
 * A story's chapters as the page shows them.
 *
 * @property canWrite false while writing is off for this account.
 * @property adding where making a new chapter stands.
 * @property menu what the menu of a chapter does.
 * @property showsEarlier true once the writer asked for the earlier chapters of a long book.
 */
private class ChapterList(
    val story: MyStory,
    val canWrite: Boolean,
    val adding: NewChapter,
    val menu: ChapterMenuActions,
    val showsEarlier: Boolean,
    val onShowEarlier: () -> Unit,
    val onAdd: () -> Unit,
) {
    val isCut = !showsEarlier && story.chapters.size > NEWEST_CHAPTERS
    val rows = if (isCut) story.chapters.takeLast(NEWEST_CHAPTERS) else story.chapters
}

/** Keeps the list for one story, and opens a chapter the plus has made. */
@Composable
private fun rememberChapterList(story: MyStory, model: WriteViewModel, canWrite: Boolean): ChapterList {
    val adding by model.newChapter.collectAsStateWithLifecycle()
    var showsEarlier by rememberSaveable(story.slug) { mutableStateOf(false) }
    OpenNewChapter(adding, model)
    val menu = ChapterMenuActions({ chapter, change -> model.change(chapter.code, change) }, model::linkCopied)
    return ChapterList(story, canWrite, adding, menu, showsEarlier, { showsEarlier = true }, { model.addChapter(story.slug) })
}

/** The chapters in reading order, and what the website does with the story. */
private fun LazyListScope.chaptersOf(list: ChapterList) {
    val story = list.story
    if (list.adding == NewChapter.Failed) {
        item(key = "failed") { PageSection { ProblemLine(stringResource(Res.string.editor__errors__createFailed)) } }
    }
    if (story.chapters.isEmpty()) {
        item(key = "empty") { PageSection(top = GhemotocSpace.huge) { NoChaptersYet(list) } }
    } else {
        item(key = "chapters") { PageSection { ChaptersTitle(story) } }
        if (list.isCut) item(key = "earlier") { PageSection(top = GhemotocSpace.none) { EarlierRow(list) } }
        pageRows(list.rows, key = { it.code }) { ChapterRow(it, list) }
    }
    item(key = "story-links") { PageSection(top = GhemotocSpace.section) { StoryLinks(story) } }
}

/** "Chapters", or "Poems" in a book of poems. */
@Composable
private fun ChaptersTitle(story: MyStory) =
    SectionTitle(stringResource(if (story.isPoetry) Res.string.appWrite__poems else Res.string.writing__storyCard__chapters))

/** How many chapters came before the ones on the page; a tap shows them. */
@Composable
private fun EarlierRow(list: ChapterList) {
    val name = if (list.story.isPoetry) Res.string.appWrite__earlierPoems else Res.string.appWrite__earlierChapters
    val count = list.story.chapters.size - NEWEST_CHAPTERS
    SettingRow(stringResource(name), onOpen = list.onShowEarlier, value = count.toString(), hasArrow = false)
}

/** One chapter, with a rating of its own, "Draft" or the day it went out, and its menu while writing is on. */
@Composable
private fun ChapterRow(chapter: MyChapter, list: ChapterList) {
    val navigator = LocalAppNavigator.current
    TitleRow(
        nameOf(chapter, list.story),
        meta = chapter.ownRating?.let { stringResource(it.word) }.orEmpty(),
        onOpen = { navigator.open(AppRoute.ChapterEditor(chapter.code)) },
        end = chapterStage(chapter),
        after = { if (list.canWrite) ChapterMenu(chapter, list.story, list.menu) },
    )
}

/** Opens the chapter the plus has made. */
@Composable
private fun OpenNewChapter(adding: NewChapter, model: WriteViewModel) {
    val navigator = LocalAppNavigator.current
    LaunchedEffect(adding) {
        if (adding is NewChapter.Made) {
            model.openedNewChapter()
            navigator.open(AppRoute.ChapterEditor(adding.code))
        }
    }
}

/** An empty story and the button that starts it. */
@Composable
private fun NoChaptersYet(list: ChapterList) {
    val title = if (list.story.isPoetry) Res.string.appWrite__noPoems else Res.string.manageChapters__noChapters
    val button: @Composable ColumnScope.() -> Unit = {
        ButtonGroup { MainButton(newChapterText(list.story), onClick = list.onAdd, isResting = list.adding == NewChapter.Making) }
    }
    StartMessage(stringResource(title), buttons = button.takeIf { list.canWrite })
}

/** The Atlas, the series, the numbers (on the website) and the settings of a story. */
@Composable
private fun StoryLinks(story: MyStory) {
    val browser = LocalUriHandler.current
    val navigator = LocalAppNavigator.current
    Column {
        SettingRow(stringResource(Res.string.atlas__home__heading), onOpen = { navigator.open(AppRoute.Atlas(story.slug)) })
        SettingRow(stringResource(Res.string.appAtlas__series__title), onOpen = { navigator.open(AppRoute.StorySeries(story.slug)) })
        if (story.chapters.isNotEmpty()) {
            SettingRow(stringResource(Res.string.storyStats__title), onOpen = { browser.openUri(WriterPages.stats(story.slug)) })
        }
        LastRow {
            SettingRow(
                stringResource(Res.string.writing__storyCard__settings),
                onOpen = { navigator.open(AppRoute.StorySettings(story.slug)) },
            )
        }
    }
}
