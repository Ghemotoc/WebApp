/*
 * A writer's page (APPS-HUB-6; board C04; the website's WriterProfilePage, S1-E5-05).
 * Who calls it: RouteScreen, for AppRoute.Writer: from a story's page and from Search.
 * What it calls next: WriterViewModel; a story, the list of every story and the bookshelves
 * through LocalAppNavigator; the Report sheet and the Block dialog.
 */
package tech.ghemotoc.ui.writer

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.ONLINE_REFRESH_MILLIS
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BandTopBar
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.BlockDialog
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__follow__failed
import tech.ghemotoc.ui.resources.people__follow__readOnly
import tech.ghemotoc.ui.resources.people__safety__unblockFailed
import tech.ghemotoc.ui.state.RepeatWhileInView
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What is open over the page. */
private enum class WriterOverlay { REPORT, BLOCK }

/**
 * What a tap on the writer's page can do.
 *
 * @property report opens the Report sheet; for a visitor, the website's public form.
 */
class WriterActions(
    val openStory: (storySlug: String) -> Unit,
    val openEveryStory: () -> Unit,
    val openShelves: () -> Unit,
    val follow: (Boolean) -> Unit,
    val unblock: () -> Unit,
    val share: () -> Unit,
    val message: () -> Unit,
    val report: () -> Unit,
    val block: () -> Unit,
    val tryAgain: () -> Unit,
)

/**
 * The writer's page, connected to the database.
 *
 * @param handle the writer's username.
 * @param modifier size and padding from the frame.
 */
@Composable
fun WriterScreen(handle: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val writer = viewModel(key = "writer-$handle-$language") { WriterViewModel(backend, language, handle) }.writer
    val state by writer.loader.state.collectAsStateWithLifecycle()
    val notice by writer.notice.collectAsStateWithLifecycle()
    val content = (state as? ScreenState.Ready)?.value
    // Saved by name, because the iPhone keeps only plain values.
    var overlayName by rememberSaveable { mutableStateOf<String?>(null) }
    val actions = writerActions(handle, writer, content?.isMember == true, onOverlay = { overlayName = it.name })

    // Back from a story, a new chapter or a follow made elsewhere shows.
    LifecycleResumeEffect(writer) {
        writer.loader.refreshQuietly()
        onPauseOrDispose { }
    }
    val isOnline by writer.isWriterOnline.collectAsStateWithLifecycle()
    val canBeOnline = content?.canBeOnline == true
    if (canBeOnline) RepeatWhileInView(writer, ONLINE_REFRESH_MILLIS, writer::askOnline)
    Box(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        Column(Modifier.fillMaxSize()) {
            BandTopBar(GhemotocTokens.colors.cardPink) {
                if (content != null) WriterMenuButtons(content, actions)
            }
            WriterBody(state, isOnline && canBeOnline, actions)
        }
        Notice(notice?.let { stringResource(wordsFor(it)) }, writer::noticeShown, Modifier.align(Alignment.BottomCenter))
    }
    if (content != null) {
        val overlay = WriterOverlay.entries.firstOrNull { it.name == overlayName }
        Overlay(overlay, content, onClose = { overlayName = null }, onBlocked = writer.loader::tryAgain)
    }
}

/** Ties each action to the loader, the navigator, the share menu or an overlay. */
@Composable
private fun writerActions(
    handle: String,
    writer: WriterLoader,
    isMember: Boolean,
    onOverlay: (WriterOverlay) -> Unit,
): WriterActions {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    return WriterActions(
        openStory = { navigator.open(AppRoute.Story(it)) },
        openEveryStory = { navigator.open(AppRoute.StoryList(StoryListKind.Writer, handle)) },
        openShelves = { navigator.open(AppRoute.WriterShelves(handle)) },
        follow = writer::follow,
        unblock = writer::unblock,
        share = { share("${GhemotocBrand.siteUrl}/u/$handle") },
        message = { navigator.open(AppRoute.Chat(handle)) },
        // Without an account the website's form takes the report (DSA art. 16: anyone can report).
        report = { if (isMember) onOverlay(WriterOverlay.REPORT) else browser.openUri("${GhemotocBrand.siteUrl}/report") },
        block = { onOverlay(WriterOverlay.BLOCK) },
        tryAgain = writer.loader::tryAgain,
    )
}

/** The Report sheet or the Block dialog. */
@Composable
private fun Overlay(overlay: WriterOverlay?, content: WriterContent, onClose: () -> Unit, onBlocked: () -> Unit) {
    val handle = content.profile.handle
    when (overlay) {
        null -> Unit
        WriterOverlay.REPORT -> ReportSheet(ReportedItem(ReportableType.PROFILE, handle, "@$handle"), onClose)
        WriterOverlay.BLOCK -> BlockDialog(
            handle = handle,
            onClose = onClose,
            onBlocked = {
                onClose()
                onBlocked()
            },
        )
    }
}

/** The line for each notice. */
private fun wordsFor(notice: WriterNotice): StringResource = when (notice) {
    WriterNotice.FollowNotSaved -> Res.string.people__follow__failed
    WriterNotice.FollowNotAllowed -> Res.string.people__follow__readOnly
    WriterNotice.NotUnblocked -> Res.string.people__safety__unblockFailed
}
