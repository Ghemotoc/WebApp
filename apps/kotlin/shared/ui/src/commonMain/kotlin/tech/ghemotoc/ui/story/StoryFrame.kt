/*
 * What the three story screens share: loading, could not load, the question in front of a work for
 * adults, the Report sheet, the Block dialog and the lines at the foot (APPS-HUB-2; boards B01,
 * B23, B25, X39, X40).
 * Who calls it: StoryScreen, AboutStoryScreen and ContentsScreen.
 * What it calls next: StoryScreenViewModel for the story; the reader and other screens through
 * LocalAppNavigator.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.BlockDialog
import tech.ghemotoc.ui.platform.canBlurPages
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__button__saveFailed
import tech.ghemotoc.ui.resources.people__follow__failed
import tech.ghemotoc.ui.resources.people__follow__readOnly
import tech.ghemotoc.ui.resources.reading__storyPage__unavailableBody
import tech.ghemotoc.ui.resources.reading__storyPage__unavailableTitle
import tech.ghemotoc.ui.resources.reading__unavailableHere__body
import tech.ghemotoc.ui.resources.reading__unavailableHere__title
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Enough blur that no line of the page can be read. */
private val GateBlur = 24.dp

/** What is open over the page. */
private enum class StoryOverlay { REPORT, BLOCK }

/**
 * Loads the story and draws one of its screens.
 *
 * @param storySlug the story.
 * @param modifier size and padding from the frame.
 * @param bar the top bar; it gets null until the story is there.
 * @param loading the skeleton in the shape of the page.
 * @param page the page of a story that can be read here.
 */
@Composable
internal fun StoryFrame(
    storySlug: String,
    modifier: Modifier,
    bar: @Composable (StoryPageContent?, StoryActions) -> Unit,
    loading: @Composable () -> Unit,
    page: @Composable (StoryPageContent, StoryActions) -> Unit,
) {
    val backend = LocalGhemotocBackend.current
    val story = viewModel(key = "story-$storySlug") { StoryScreenViewModel(backend, storySlug) }.story
    val state by story.loader.state.collectAsStateWithLifecycle()
    val content = (state as? ScreenState.Ready)?.value
    // Which one is open survives turning the phone, as the typed report itself does.
    // Saved by name, because the iPhone keeps only plain values.
    var overlayName by rememberSaveable { mutableStateOf<String?>(null) }
    val overlay = StoryOverlay.entries.firstOrNull { it.name == overlayName }
    val actions = storyActions(storySlug, story, content, onOverlay = { overlayName = it.name })

    // Back from a chapter, the main button has moved on.
    LifecycleResumeEffect(story) {
        story.loader.refreshQuietly()
        onPauseOrDispose { }
    }
    Box(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        Column(Modifier.fillMaxSize().frosted(content?.gate != null, GhemotocTokens.colors.navGlass)) {
            StatusBarStrip()
            bar(content, actions)
            StoryBody(state, onTryAgain = story.loader::tryAgain, loading) { page(it, actions) }
        }
        StoryNoticeLine(story, Modifier.align(Alignment.BottomCenter))
    }
    if (content?.gate != null) GateOver(story, content, content.gate)
    if (content != null) Overlay(overlay, content, onClose = { overlayName = null })
}

/** Ties each action to the loader, the navigator, the share menu or an overlay. */
@Composable
private fun storyActions(
    storySlug: String,
    story: StoryPageLoader,
    content: StoryPageContent?,
    onOverlay: (StoryOverlay) -> Unit,
): StoryActions {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    return StoryActions(
        openChapter = { navigator.open(AppRoute.Chapter(storySlug, it)) },
        openAbout = { navigator.open(AppRoute.StoryAbout(storySlug)) },
        openContents = { navigator.open(AppRoute.StoryContents(storySlug)) },
        pickShelf = story::pickShelf,
        follow = story::follow,
        share = { share("${GhemotocBrand.siteUrl}/s/$storySlug") },
        // A report from the app needs an account; without one the website's form takes it
        // (DSA art. 16: anyone can report).
        report = {
            if (content?.isMember == true) onOverlay(StoryOverlay.REPORT) else browser.openUri("${GhemotocBrand.siteUrl}/report")
        },
        block = { onOverlay(StoryOverlay.BLOCK) },
    )
}

/** Blurs the page behind the question and hides it from screen readers; plain colour where blur can't. */
private fun Modifier.frosted(isClosed: Boolean, cover: Color): Modifier = when {
    !isClosed -> this
    canBlurPages -> blur(GateBlur).clearAndSetSemantics { }
    else -> drawWithContent { drawRect(cover) }.clearAndSetSemantics { }
}

/** The state under the bar. */
@Composable
private fun StoryBody(
    state: ScreenState<StoryPageContent>,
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
            else -> Column(Modifier.verticalScroll(rememberScrollState())) {
                PageSection { CouldNotLoad(state.problem, failedTries, onTryAgain) }
            }
        }
        is ScreenState.Ready -> when (state.value.story.unavailableHere) {
            true -> StoryMessage(Res.string.reading__unavailableHere__title, Res.string.reading__unavailableHere__body)
            else -> page(state.value)
        }
    }
}

/** The story is gone, private or rated for older readers; the page doesn't say which. */
@Composable
private fun StoryUnavailable() =
    StoryMessage(Res.string.reading__storyPage__unavailableTitle, Res.string.reading__storyPage__unavailableBody)

/** A heading and one line, in place of the page. */
@Composable
internal fun StoryMessage(title: StringResource, body: StringResource) {
    Column(Modifier.verticalScroll(rememberScrollState())) {
        PageSection(top = 24) { SectionHeading(stringResource(title)) }
        PageSection(top = 8) {
            Text(
                stringResource(body),
                style = MaterialTheme.typography.bodyMedium,
                color = GhemotocTokens.colors.body,
            )
        }
    }
}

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
    StoryGate(work, step, GateActions(accept = loader::openWork, goBack = navigator::back))
}

/** The Report sheet or the Block dialog. */
@Composable
private fun Overlay(overlay: StoryOverlay?, content: StoryPageContent, onClose: () -> Unit) {
    val navigator = LocalAppNavigator.current
    val story = content.story
    when (overlay) {
        null -> Unit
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

/** One line at the foot when a change didn't go through; screen readers read it out. */
@Composable
private fun StoryNoticeLine(story: StoryPageLoader, modifier: Modifier) {
    val notice by story.notice.collectAsStateWithLifecycle()
    val host = remember { SnackbarHostState() }
    val words = notice?.let { stringResource(wordsFor(it)) }
    LaunchedEffect(words) {
        if (words != null) {
            host.showSnackbar(words)
            story.noticeShown()
        }
    }
    SnackbarHost(host, modifier.windowInsetsPadding(WindowInsets.safeDrawing))
}

/** The line for each notice. */
private fun wordsFor(notice: StoryNotice): StringResource = when (notice) {
    StoryNotice.ShelfNotSaved -> Res.string.library__button__saveFailed
    StoryNotice.FollowNotSaved -> Res.string.people__follow__failed
    StoryNotice.FollowNotAllowed -> Res.string.people__follow__readOnly
}
