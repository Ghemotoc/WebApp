/*
 * The reader (APPS-HUB-3; boards B02 to B04, B15 to B17, B25, B27, X11, X39 and X40).
 * Who calls it: RouteScreen for AppRoute.Chapter.
 * What it calls next: ReaderViewModel for the chapter, ReaderPage to draw it, and the Report sheet,
 * the text sheet and the question in front of a work for adults over it.
 *
 * The next chapter takes the place of this one, so Back always returns to where the reader came
 * from, however many chapters they read on.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.delay
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.data.ReadingSettingsState
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.chapterPaper
import tech.ghemotoc.data.minutesIntoTheDay
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reading.paperColours
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__pictures__chapter__reportLabel
import tech.ghemotoc.ui.resources.reading__likes__failed
import tech.ghemotoc.ui.resources.reading__likes__readOnly
import tech.ghemotoc.ui.resources.reading__reader__chapterBar
import tech.ghemotoc.ui.resources.reading__reader__unavailableBody
import tech.ghemotoc.ui.resources.reading__reader__unavailableTitle
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.story.GateActions
import tech.ghemotoc.ui.story.GateWork
import tech.ghemotoc.ui.story.StoryGate
import tech.ghemotoc.ui.story.StoryMessage
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocTheme

/** From this width on the short side, the place is saved as read on a tablet. */
private val TabletWidth = GhemotocFixed.sideMenuFromWidth

/** How long a chapter waits for the saved text settings before it opens with the usual ones. */
private val LongestSettingsWait = 1.seconds

/** What is open over the page. */
private enum class ReaderOverlay { TEXT, REPORT }

/**
 * The reader.
 *
 * @param storySlug the story.
 * @param chapterCode the chapter it opens on.
 * @param modifier size and padding from the frame.
 */
@Composable
fun ReaderScreen(storySlug: String, chapterCode: String, modifier: Modifier = Modifier) {
    var openCode by rememberSaveable(chapterCode) { mutableStateOf(chapterCode) }
    val address = ReaderAddress(storySlug, openCode, deviceKind())
    // A new key starts the next chapter at its top, with nothing left open from the last one.
    key(openCode) { ReaderForChapter(address, modifier) { openCode = it } }
}

/** "tablet" or "phone", the words save_reading_position() takes. */
@Composable
private fun deviceKind(): String {
    val window = LocalWindowInfo.current.containerSize
    val shortSide = with(LocalDensity.current) { minOf(window.width, window.height).toDp() }
    return if (shortSide >= TabletWidth) "tablet" else "phone"
}

/**
 * How the open chapter looks.
 *
 * @property settings the reader's settings, with the paper this chapter shows.
 * @property pageColour the page behind the words and the bars.
 */
internal class ChapterLook(
    val settings: ReadingSettings,
    val pageColour: Color,
    val isPhoneDark: Boolean,
    val couldNotSave: Boolean,
)

/** One chapter with its page colour, from loading to its last line. */
@Composable
private fun ReaderForChapter(address: ReaderAddress, modifier: Modifier, onOpenChapter: (String) -> Unit) {
    val backend = LocalGhemotocBackend.current
    val reader = viewModel(key = "chapter-${address.storySlug}-${address.chapterCode}") { ReaderViewModel(backend, address) }.reader
    val state by reader.loader.state.collectAsStateWithLifecycle()
    val reading by backend.readingSettings.state.collectAsStateWithLifecycle()
    // Night by the clock is decided once, so the page never changes colour under the reader's eyes.
    val openedAt = rememberSaveable { minutesIntoTheDay() }
    var pickedPaper by rememberSaveable { mutableStateOf<String?>(null) }
    val paper = chapterPaper(reading.settings, openedAt, ReadingPaper.entries.firstOrNull { it.name == pickedPaper })
    val isPhoneDark = isSystemInDarkTheme()
    // Leaving the chapter or the app saves the place at once.
    LifecycleResumeEffect(reader) { onPauseOrDispose { reader.leaving() } }
    Column(modifier.fillMaxSize()) {
        // The strip behind the clock keeps the phone's own colours, so the clock can always be read.
        StatusBarStrip()
        GhemotocTheme(night = isPhoneDark || paper == ReadingPaper.BLACK) {
            val pageColour = paperColours(paper).page
            val look = ChapterLook(reading.settings.copy(paper = paper), pageColour, isPhoneDark, reading.couldNotSave)
            Box(Modifier.fillMaxSize().background(pageColour)) {
                ReaderBody(shownState(state, reading), reader, address, look, { pickedPaper = it.name }, onOpenChapter)
                ReaderNoticeLine(reader, Modifier.align(Alignment.BottomCenter))
            }
        }
    }
}

/** Holds the first drawing for the settings, so the text doesn't change size as it opens; never for long. */
@Composable
private fun shownState(state: ScreenState<ReaderContent>, reading: ReadingSettingsState): ScreenState<ReaderContent> {
    var isWaitOver by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        delay(LongestSettingsWait)
        isWaitOver = true
    }
    val isSettled = reading.isLoaded || reading.couldNotLoad || isWaitOver
    return if (isSettled || state !is ScreenState.Ready) state else ScreenState.Loading
}

/** The state under the status bar. */
@Composable
private fun ReaderBody(
    state: ScreenState<ReaderContent>,
    reader: ReaderLoader,
    address: ReaderAddress,
    look: ChapterLook,
    onPaper: (ReadingPaper) -> Unit,
    onOpenChapter: (String) -> Unit,
) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        is ScreenState.Ready -> when (val content = state.value) {
            is ReaderContent.NotTranslated -> MissingTranslationPage(content.answer, look.pageColour, onOpenChapter)
            is ReaderContent.Chapter -> OpenChapter(content, reader, address, look, onPaper, onOpenChapter)
        }
        else -> Column {
            ScreenTopBar(background = look.pageColour)
            when {
                state is ScreenState.Loading -> PageSection {
                    LoadingPlaceholder(stringResource(Res.string.reading__reader__chapterBar)) { ReaderSkeleton() }
                }
                state is ScreenState.Problem && state.problem != DataProblem.NotFound ->
                    Column(Modifier.verticalScroll(rememberScrollState())) {
                        PageSection { CouldNotLoad(state.problem, failedTries, reader.loader::tryAgain) }
                    }
                else -> ChapterUnavailable()
            }
        }
    }
}

/** The chapter is gone, private or rated for older readers; the page doesn't say which. */
@Composable
private fun ChapterUnavailable() =
    StoryMessage(Res.string.reading__reader__unavailableTitle, Res.string.reading__reader__unavailableBody)

/** The chapter, or what stands in front of it, and the sheets over it. */
@Composable
private fun OpenChapter(
    content: ReaderContent.Chapter,
    reader: ReaderLoader,
    address: ReaderAddress,
    look: ChapterLook,
    onPaper: (ReadingPaper) -> Unit,
    onOpenChapter: (String) -> Unit,
) {
    // Saved by name, because the iPhone keeps only plain values.
    var overlayName by rememberSaveable { mutableStateOf<String?>(null) }
    var footnote by remember { mutableStateOf<TextRun.Footnote?>(null) }
    var reportedPicture by remember { mutableStateOf<ChapterPart.Picture?>(null) }
    val chapter = content.answer
    val actions = readerActions(content, reader, address, onOpenChapter) { overlayName = it.name }
    val reportPicture = pictureReport(content) { reportedPicture = it }
    val textLook = textLook(look.settings, chapter.story.languageCode, { footnote = it }, reportPicture)

    when (doorOf(chapter)) {
        ReaderDoor.OPEN -> ReaderPage(
            content,
            readerText(content),
            textLook,
            look.pageColour,
            actions,
            look.settings.timeLeft,
            reader::movedTo,
        )
        ReaderDoor.NO_TEXT -> Column {
            ReaderBar(chapter, look.pageColour, actions)
            ChapterUnavailable()
        }
        ReaderDoor.LOG_IN -> Column {
            ReaderBar(chapter, look.pageColour, actions)
            MembersOnly(needsAgeCheck = chapter.adultGate == AGE_CHECK_GATE)
        }
        ReaderDoor.GATE -> {
            ReaderBar(chapter, look.pageColour, actions)
            GateOver(reader, content)
        }
    }
    footnote?.let { FootnoteSheet(it, textLook, onClose = { footnote = null }) }
    reportedPicture?.let { PictureReportSheet(it, onClose = { reportedPicture = null }) }
    val close = { overlayName = null }
    when (overlayName) {
        ReaderOverlay.TEXT.name ->
            TextSheet(look.settings, look.isPhoneDark, look.couldNotSave, textSheetActions(onPaper, close))
        ReaderOverlay.REPORT.name ->
            ReportSheet(ReportedItem(ReportableType.CHAPTER, chapter.id, reportLabel(chapter)), close)
    }
}

/** What the text sheet does: a change goes to the shared settings, a paper also to this chapter. */
@Composable
private fun textSheetActions(onPaper: (ReadingPaper) -> Unit, close: () -> Unit): TextSheetActions {
    val keeper = LocalGhemotocBackend.current.readingSettings
    val navigator = LocalAppNavigator.current
    return TextSheetActions(
        pickPaper = { paper ->
            // Picked by hand it wins over night by the clock until the next chapter.
            onPaper(paper)
            keeper.change { it.copy(paper = paper) }
        },
        change = keeper::change,
        openMore = {
            close()
            navigator.open(AppRoute.SettingsPart(SettingsPage.Reading))
        },
        close = close,
    )
}

/** What Report under a picture does; null on the writer's own chapter (CLAUDE.md rule 6). */
@Composable
private fun pictureReport(
    content: ReaderContent.Chapter,
    onOpen: (ChapterPart.Picture) -> Unit,
): ((ChapterPart.Picture) -> Unit)? {
    val browser = LocalUriHandler.current
    return when {
        content.answer.isOwner == true -> null
        content.isMember -> onOpen
        // Without an account, the website's form takes the report (DSA art. 16: anyone can report).
        else -> { _ -> browser.openUri("${GhemotocBrand.siteUrl}/report") }
    }
}

/** The Report sheet for one picture, named by its description as on the website. */
@Composable
private fun PictureReportSheet(picture: ChapterPart.Picture, onClose: () -> Unit) {
    val label = stringResource(Res.string.common__pictures__chapter__reportLabel, picture.description)
    ReportSheet(ReportedItem(ReportableType.PICTURE, picture.pictureId, label), onClose)
}

/** Ties each button to the loader, the navigator, the share menu or a sheet. */
@Composable
private fun readerActions(
    content: ReaderContent.Chapter,
    reader: ReaderLoader,
    address: ReaderAddress,
    onOpenChapter: (String) -> Unit,
    onOverlay: (ReaderOverlay) -> Unit,
): ReaderActions {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    val slug = address.storySlug
    return ReaderActions(
        openChapter = onOpenChapter,
        openText = { onOverlay(ReaderOverlay.TEXT) },
        openContents = { navigator.open(AppRoute.StoryContents(slug)) },
        openAbout = { navigator.open(AppRoute.StoryAbout(slug)) },
        openStory = { navigator.open(AppRoute.Story(slug)) },
        share = { share("${GhemotocBrand.siteUrl}/s/$slug/${address.chapterCode}") },
        // Without an account, the website's form takes the report (DSA art. 16: anyone can report).
        report = {
            if (content.isMember) onOverlay(ReaderOverlay.REPORT) else browser.openUri("${GhemotocBrand.siteUrl}/report")
        },
        like = reader::like,
    )
}

/** The question in front of a work for adults, or of a historical document. */
@Composable
private fun GateOver(reader: ReaderLoader, content: ReaderContent.Chapter) {
    val chapter = content.answer
    val question = reader.questionFor(chapter) ?: return
    val step by reader.gateStep.collectAsStateWithLifecycle()
    val navigator = LocalAppNavigator.current
    val work = GateWork(
        question = question,
        title = chapter.story.title,
        author = chapter.shownWriter,
        // get_chapter() doesn't send the writer's content note; the story page shows it.
        contentNote = "",
        historical = chapter.story.historicalDocument,
        isMember = content.isMember,
        asksAgeOnly = chapter.matureGate == null,
    )
    StoryGate(work, step, GateActions(accept = reader::answerGate, goBack = navigator::back))
}

/** One line at the foot when a like didn't go through; screen readers read it out. */
@Composable
private fun ReaderNoticeLine(reader: ReaderLoader, modifier: Modifier) {
    val notice by reader.notice.collectAsStateWithLifecycle()
    val host = remember { SnackbarHostState() }
    val words = when (notice) {
        null -> null
        ReaderNotice.LikeNotSaved -> stringResource(Res.string.reading__likes__failed)
        ReaderNotice.LikeNotAllowed -> stringResource(Res.string.reading__likes__readOnly)
    }
    LaunchedEffect(words) {
        if (words != null) {
            host.showSnackbar(words)
            reader.noticeShown()
        }
    }
    SnackbarHost(host, modifier.windowInsetsPadding(WindowInsets.safeDrawing))
}
