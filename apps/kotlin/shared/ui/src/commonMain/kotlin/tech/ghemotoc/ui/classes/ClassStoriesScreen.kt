/*
 * The stories only a class reads (S1-E16-25; board G04).
 * Who calls it: RouteScreen, for the route ClassStories: from the class's page.
 * What it calls next: ClassStoriesLoader; the story's page; the windows to share one and to make
 * one's own public again; the new story window for a member who has none to share.
 */
package tech.ghemotoc.ui.classes

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ProfileStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.LineUnderBar
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.ownstory.rememberNewStory
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__noOwnStoriesNote
import tech.ghemotoc.ui.resources.appClasses__noStories
import tech.ghemotoc.ui.resources.appClasses__noStoriesNote
import tech.ghemotoc.ui.resources.appClasses__publicNote
import tech.ghemotoc.ui.resources.appClasses__publicQuestion
import tech.ghemotoc.ui.resources.appClasses__shareStoryNote
import tech.ghemotoc.ui.resources.appClasses__shared
import tech.ghemotoc.ui.resources.appClasses__sharedNote
import tech.ghemotoc.ui.resources.spaces__classPage__chapters
import tech.ghemotoc.ui.resources.spaces__classPage__share
import tech.ghemotoc.ui.resources.spaces__classPage__shareCancel
import tech.ghemotoc.ui.resources.spaces__classPage__shareConfirm
import tech.ghemotoc.ui.resources.spaces__classPage__shareLabel
import tech.ghemotoc.ui.resources.spaces__classPage__shareNone
import tech.ghemotoc.ui.resources.spaces__classStories__makePublic
import tech.ghemotoc.ui.resources.spaces__classStories__makePublicLabel
import tech.ghemotoc.ui.resources.yourWriting__newStory
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText

/** Which window is open. */
private sealed interface StoriesWindow {
    data object Share : StoriesWindow

    data class MakePublic(val story: StoryCardAnswer) : StoriesWindow
}

/** The page. @param slug the class's address. */
@Composable
fun ClassStoriesScreen(slug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "class-stories-$slug") { ClassStoriesViewModel(backend, slug) }.stories
    val state by loader.page.state.collectAsStateWithLifecycle()
    val sharing by loader.sharing.collectAsStateWithLifecycle()
    var window by remember { mutableStateOf<StoriesWindow?>(null) }
    // A story published meanwhile can be shared as soon as the member is back.
    LifecycleResumeEffect(loader) {
        loader.page.refreshQuietly()
        onPauseOrDispose { }
    }
    // Shared or made public: the window has done its work.
    LaunchedEffect(sharing.done) { if (sharing.done > 0) window = null }
    val title = stringResource(Res.string.appClasses__shared)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, loader.page::tryAgain, { RowsSkeleton() }, { JoinOrLogIn() }) { page ->
            val share = {
                loader.loadChoices()
                window = StoriesWindow.Share
            }
            StoriesList(page, share, onMakePublic = { window = StoriesWindow.MakePublic(it) })
        }
    }
    val className = (state as? ScreenState.Ready)?.value?.className.orEmpty()
    val close = {
        loader.forgetProblem()
        window = null
    }
    when (val open = window) {
        null -> Unit
        StoriesWindow.Share -> ShareStoryWindow(className, loader, sharing, close)
        is StoriesWindow.MakePublic -> MakePublicWindow(open.story, sharing, { loader.makePublic(open.story.slug) }, close)
    }
}

/** Who reads them, every story, and Share a story. */
@Composable
private fun StoriesList(page: ClassStoriesPage, onShare: () -> Unit, onMakePublic: (StoryCardAnswer) -> Unit) {
    val navigator = LocalAppNavigator.current
    if (page.stories.isEmpty()) return NothingShared(page, onShare)
    PageList(startsWithLine = true) {
        item(key = "note") {
            LineUnderBar(stringResource(Res.string.appClasses__sharedNote, page.className))
        }
        pageRows(page.stories, key = { it.slug }) { story ->
            val isMine = story.writer.handle == page.myHandle
            SharedStoryRow(story, { navigator.open(AppRoute.Story(story.slug)) }, { onMakePublic(story) }.takeIf { isMine })
        }
        if (page.canShare) item(key = "share") { PageSection(top = GhemotocSpace.section) { ButtonGroup { ShareButton(onShare) } } }
    }
}

/** Nobody shared yet: the page asks only for what this member can do. */
@Composable
private fun NothingShared(page: ClassStoriesPage, onShare: () -> Unit) {
    val newStory = rememberNewStory()
    StartPage {
        StartMessage(
            stringResource(Res.string.appClasses__noStories),
            when {
                // A teacher or a member of a closed class can't share, so the line would ask for the impossible.
                !page.canShare -> null
                page.hasOwnStory -> stringResource(Res.string.appClasses__noStoriesNote)
                else -> stringResource(Res.string.appClasses__noOwnStoriesNote)
            },
            tile = GhemotocIcons.People,
            buttons = if (!page.canShare) null else ({
                ButtonGroup {
                    if (page.hasOwnStory) ShareButton(onShare) else MainButton(stringResource(Res.string.yourWriting__newStory), newStory.open)
                }
            }),
        )
    }
}

@Composable
private fun ShareButton(onShare: () -> Unit) = MainButton(stringResource(Res.string.spaces__classPage__share), onShare)

/** One story; the member's own has a menu with Make public. */
@Composable
private fun SharedStoryRow(story: StoryCardAnswer, onOpen: () -> Unit, onMakePublic: (() -> Unit)?) {
    val chapters = pluralStringResource(Res.plurals.spaces__classPage__chapters, story.chapterCount, story.chapterCount)
    ListRow(
        story.title,
        metaLine(story.writer.shownName, chapters),
        titleLook(GhemotocText.titleRow.inLanguage(story.languageCode)),
        onOpen,
        after = {
            if (onMakePublic != null) BarMenu(stringResource(Res.string.spaces__classStories__makePublicLabel, story.title)) { close ->
                MenuLine(stringResource(Res.string.spaces__classStories__makePublic), close, onPick = onMakePublic)
            }
        },
    )
}

/** Asks before a story leaves the class and goes public. */
@Composable
private fun MakePublicWindow(story: StoryCardAnswer, sharing: SharingStory, onYes: () -> Unit, onClose: () -> Unit) = WindowPage(
    stringResource(Res.string.appClasses__publicQuestion),
    onClose,
    buttons = {
        MainButton(stringResource(Res.string.spaces__classStories__makePublic), onYes, isResting = sharing.isSaving)
        QuietButton(stringResource(Res.string.spaces__classPage__shareCancel), onClose)
    },
) {
    WindowText(stringResource(Res.string.appClasses__publicNote, story.title))
    sharing.problem?.let { ProblemLine(stringResource(it.words)) }
}

/** Two steps: which story, then what sharing it means. */
@Composable
private fun ShareStoryWindow(className: String, loader: ClassStoriesLoader, sharing: SharingStory, onClose: () -> Unit) {
    val choices by loader.choices.collectAsStateWithLifecycle()
    var picked by remember { mutableStateOf<ProfileStory?>(null) }
    val story = picked
    WindowPage(
        stringResource(Res.string.spaces__classPage__share),
        onClose,
        onBack = if (story == null) null else ({ picked = null }),
        buttons = if (story == null) null else ({
            MainButton(
                stringResource(Res.string.spaces__classPage__shareConfirm),
                { loader.share(story.slug) },
                isResting = sharing.isSaving,
            )
        }),
        contentKey = story?.slug,
    ) {
        if (story == null) {
            StoryChoices(choices, loader::loadChoices) { picked = it }
        } else {
            WindowText(stringResource(Res.string.appClasses__shareStoryNote, className, story.title))
            sharing.problem?.let { ProblemLine(stringResource(it.words)) }
        }
    }
}

/** The member's published stories. */
@Composable
private fun StoryChoices(state: ScreenState<List<ProfileStory>>, onTryAgain: () -> Unit, onPick: (ProfileStory) -> Unit) {
    when (state) {
        ScreenState.Loading -> LoadingPlaceholder(stringResource(Res.string.spaces__classPage__shareLabel)) { RowsSkeleton() }
        is ScreenState.Problem -> CouldNotLoad(state.problem, rememberFailedTries(state), onTryAgain)
        ScreenState.Empty -> Unit
        is ScreenState.Ready ->
            if (state.value.isEmpty()) {
                WindowText(stringResource(Res.string.spaces__classPage__shareNone))
            } else {
                Column {
                    state.value.forEachIndexed { index, story ->
                        CompositionLocalProvider(LocalHasLineUnder provides (index != state.value.lastIndex)) {
                            SettingRow(story.title, { onPick(story) })
                        }
                    }
                }
            }
    }
}
