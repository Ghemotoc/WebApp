/*
 * What the story screens share: loading, could not load, the question in front of a work for
 * adults, the windows (Details, Download, Report, Block) and the lines at the foot (APPS-HUB-2; S1-E16-18c;
 * boards B01, B11, B23, B25, X39, X40).
 * Who calls it: StoryScreen and ContentsScreen.
 * What it calls next: StoryScreenViewModel for the story; the reader and other screens through
 * LocalAppNavigator.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.classicdownload.ClassicDownloadWindow
import tech.ghemotoc.ui.classicdownload.DownloadableBook
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.BlockDialog
import tech.ghemotoc.ui.platform.canBlurPages
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__gone
import tech.ghemotoc.ui.resources.appStory__notInTheApp
import tech.ghemotoc.ui.resources.classicDownload__saved
import tech.ghemotoc.ui.resources.library__button__saveFailed
import tech.ghemotoc.ui.resources.library__thanks__failed
import tech.ghemotoc.ui.resources.library__thanks__notActive
import tech.ghemotoc.ui.resources.people__follow__failed
import tech.ghemotoc.ui.resources.people__follow__readOnly
import tech.ghemotoc.ui.resources.reading__likes__failed
import tech.ghemotoc.ui.resources.reading__storyLikes__readOnly
import tech.ghemotoc.ui.resources.reading__storyPage__unavailableTitle
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Enough blur that no line of the page can be read. */
private val GateBlur = GhemotocFixed.gateBlur

/** How much of the page's own color lies over the blur (the drawing's frost). */
private const val FROST = 0.55f

/** What is open over the page. */
private enum class StoryOverlay { DETAILS, REPORT, BLOCK, DOWNLOAD }

/**
 * Loads the story and draws one of its screens.
 *
 * @param storySlug the story.
 * @param modifier size and padding from the frame.
 * @param bar the top bar with the strip behind the clock, because each page has its own color there; it gets
 *   null until the story is there.
 * @param loading the skeleton in the shape of the page.
 * @param page the page of a story that can be read here.
 * @param onOpenEdition shows the story in another language; only the story page offers it.
 * @param opensOwnLanguage true to go to the language this reader should see, before anything is drawn.
 */
@Composable
internal fun StoryFrame(
    storySlug: String,
    modifier: Modifier,
    bar: @Composable (StoryPageContent?, StoryActions) -> Unit,
    loading: @Composable () -> Unit,
    page: @Composable (StoryPageContent, StoryActions, StoryAround) -> Unit,
    onOpenEdition: (storySlug: String) -> Unit = {},
    opensOwnLanguage: Boolean = false,
) {
    val backend = LocalGhemotocBackend.current
    val appLanguage = interfaceLanguage()
    val story = viewModel(key = "story-$storySlug") { StoryScreenViewModel(backend, storySlug, appLanguage) }.story
    val loaded by story.loader.state.collectAsStateWithLifecycle()
    // The skeleton stays until the right language is there, so no page shows for a moment and goes.
    val otherEdition = (loaded as? ScreenState.Ready)?.value?.opensInstead?.takeIf { opensOwnLanguage }
    LaunchedEffect(otherEdition) { if (otherEdition != null) onOpenEdition(otherEdition) }
    val state = if (otherEdition == null) loaded else ScreenState.Loading
    val content = (state as? ScreenState.Ready)?.value
    val around by story.around.collectAsStateWithLifecycle()
    // Nothing about a story that still asks first, or that this country can't open.
    val mayReadAround = content != null && content.gate == null && content.story.unavailableHere != true
    LaunchedEffect(story, mayReadAround) { if (mayReadAround) story.readAround() }
    // Which one is open survives turning the phone, as the typed report itself does.
    // Saved by name, because the iPhone keeps only plain values.
    var overlayName by rememberSaveable { mutableStateOf<String?>(null) }
    val overlay = StoryOverlay.entries.firstOrNull { it.name == overlayName }
    val actions = storyActions(storySlug, story, content, onOpenEdition) { overlayName = it.name }

    // Back from a chapter, the main button has moved on.
    LifecycleResumeEffect(story) {
        story.loader.refreshQuietly()
        onPauseOrDispose { }
    }
    Box(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        Column(Modifier.fillMaxSize().frosted(content?.gate != null)) {
            bar(content, actions)
            StoryBody(state, actions, onTryAgain = story.loader::tryAgain, loading) { page(it, actions, around) }
        }
        StoryNoticeLine(story, Modifier.align(Alignment.BottomCenter))
    }
    if (content?.gate != null) GateOver(story, content, content.gate)
    if (content != null) Overlay(overlay, content, story, onClose = { overlayName = null })
}

/** Ties each action to the loader, the navigator, the share menu or an overlay. */
@Composable
private fun storyActions(
    storySlug: String,
    story: StoryPageLoader,
    content: StoryPageContent?,
    onOpenEdition: (storySlug: String) -> Unit,
    onOverlay: (StoryOverlay) -> Unit,
): StoryActions {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    return StoryActions(
        openChapter = { navigator.open(AppRoute.Chapter(storySlug, it)) },
        continueChapter = { navigator.open(AppRoute.Chapter(storySlug, it, atPlace = true)) },
        openDetails = { onOverlay(StoryOverlay.DETAILS) },
        openContents = { navigator.open(AppRoute.StoryContents(storySlug)) },
        openEdition = { editionSlug ->
            story.languagePicked(editionSlug)
            onOpenEdition(editionSlug)
        },
        openWriter = { content?.let { navigator.open(AppRoute.Writer(it.story.writer.handle)) } },
        openSeries = { navigator.open(AppRoute.Series(it)) },
        pickShelf = story::pickShelf,
        download = { onOverlay(StoryOverlay.DOWNLOAD) },
        follow = story::follow,
        like = story::like,
        share = { share("${GhemotocBrand.siteUrl}/s/$storySlug") },
        // A report from the app needs an account; without one the website's form takes it
        // (DSA art. 16: anyone can report).
        report = {
            if (content?.isMember == true) onOverlay(StoryOverlay.REPORT) else browser.openUri("${GhemotocBrand.siteUrl}/report")
        },
        block = { onOverlay(StoryOverlay.BLOCK) },
        thank = story::thank,
        around = AroundActions(
            openList = { kind, key, mood -> navigator.open(AppRoute.StoryList(kind, key, mood = mood)) },
            openStory = { navigator.open(AppRoute.Story(it)) },
        ),
    )
}

/** Blurs the page behind the question and hides it from screen readers; plain color where blur can't. */
@Composable
private fun Modifier.frosted(isClosed: Boolean): Modifier {
    if (!isClosed) return this
    val paper = GhemotocTokens.colors.paper
    val plain = GhemotocTokens.colors.surfaceBox
    val closed = if (canBlurPages) {
        // The page's own color over the blur, so that the window stands out from it.
        drawWithContent {
            drawContent()
            drawRect(paper.copy(alpha = FROST))
        }.blur(GateBlur)
    } else {
        drawWithContent { drawRect(plain) }
    }
    return closed.clearAndSetSemantics { }
}

/** The state under the bar. */
@Composable
private fun StoryBody(
    state: ScreenState<StoryPageContent>,
    actions: StoryActions,
    onTryAgain: () -> Unit,
    loading: @Composable () -> Unit,
    page: @Composable (StoryPageContent) -> Unit,
) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        ScreenState.Loading -> PageSection { loading() }
        // A story that isn't there answers NotFound, so the loader never sends Empty.
        ScreenState.Empty -> StoryUnavailable()
        is ScreenState.Problem -> when (state.problem) {
            DataProblem.NotFound -> StoryUnavailable()
            DataProblem.NotInTheApp -> NotInTheApp()
            else -> StartPage { CouldNotLoad(state.problem, failedTries, onTryAgain) }
        }
        is ScreenState.Ready -> when (state.value.story.unavailableHere) {
            true -> StoryNotHere(state.value.story, actions.openWriter)
            else -> page(state.value)
        }
    }
}

/** The story is gone, private or rated for older readers; the page doesn't say which. */
@Composable
private fun StoryUnavailable() =
    StoryMessage(Res.string.reading__storyPage__unavailableTitle, Res.string.appStory__gone)

/**
 * A link led to a work that the apps don't show (S1-E5-53). The sentence is the same for every reader and
 * stands alone: no title, cover, writer or rating beside it, and no way to the website (LEGAL, 1 Jan 2027).
 */
@Composable
internal fun NotInTheApp() = StoryMessage(Res.string.appStory__notInTheApp)

/** A heading, and one line when there is more to say, in place of the page. */
@Composable
internal fun StoryMessage(title: StringResource, body: StringResource? = null) =
    StartPage { StartMessage(stringResource(title), body?.let { stringResource(it) }, isWholePage = true) }

/** The question over the frosted page. */
@Composable
private fun GateOver(loader: StoryPageLoader, content: StoryPageContent, question: GateQuestion) {
    val step by loader.gateStep.collectAsStateWithLifecycle()
    val navigator = LocalAppNavigator.current
    val story = content.story
    val work = GateWork(
        question = question,
        title = story.title,
        author = story.shownWriter,
        contentNote = story.labels.contentNote,
        historical = story.historicalDocument,
        isMember = content.isMember,
    )
    StoryGate(work, step, GateActions(accept = loader::openWork, checkAge = { navigator.open(AppRoute.AgeCheck) }, goBack = navigator::back))
}

/** The window that is open, if any. */
@Composable
private fun Overlay(overlay: StoryOverlay?, content: StoryPageContent, loader: StoryPageLoader, onClose: () -> Unit) {
    val navigator = LocalAppNavigator.current
    val story = content.story
    when (overlay) {
        null -> Unit
        StoryOverlay.DETAILS -> StoryDetails(
            story,
            onOpenTag = { tag ->
                onClose()
                navigator.open(AppRoute.StoryList(StoryListKind.Tag, tag))
            },
            onOpenPrompt = { page ->
                onClose()
                navigator.open(page)
            },
            onClose = onClose,
        )
        StoryOverlay.DOWNLOAD -> content.download?.let { facts ->
            ClassicDownloadWindow(content, DownloadableBook(story, facts, loader.downloads), onClose) { fileName ->
                loader.fileSaved(fileName)
                onClose()
            }
        }
        StoryOverlay.REPORT -> ReportSheet(ReportedItem(ReportableType.STORY, story.id, story.title), onClose)
        StoryOverlay.BLOCK -> BlockDialog(
            handle = story.writer.handle,
            onClose = onClose,
            onBlocked = {
                onClose()
                navigator.back()
            },
        )
    }
}

/** One line at the foot: a change that didn't go through, or a saved file; screen readers read it out. */
@Composable
private fun StoryNoticeLine(story: StoryPageLoader, modifier: Modifier) {
    val notice by story.notice.collectAsStateWithLifecycle()
    Notice(notice?.let { wordsFor(it) }, story::noticeShown, modifier)
}

/** The line for each notice. */
@Composable
private fun wordsFor(notice: StoryNotice): String = when (notice) {
    StoryNotice.ShelfNotSaved -> stringResource(Res.string.library__button__saveFailed)
    StoryNotice.FollowNotSaved -> stringResource(Res.string.people__follow__failed)
    StoryNotice.FollowNotAllowed -> stringResource(Res.string.people__follow__readOnly)
    StoryNotice.LikeNotSaved -> stringResource(Res.string.reading__likes__failed)
    StoryNotice.LikeNotAllowed -> stringResource(Res.string.reading__storyLikes__readOnly)
    StoryNotice.ThanksNotSent -> stringResource(Res.string.library__thanks__failed)
    StoryNotice.ThanksNotActive -> stringResource(Res.string.library__thanks__notActive)
    is StoryNotice.FileSaved -> stringResource(Res.string.classicDownload__saved, notice.fileName)
}
