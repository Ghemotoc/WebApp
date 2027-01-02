/*
 * The reader (APPS-HUB-3; boards B02 to B04, B15 to B17, B25, B27, X11, X39 and X40).
 * Who calls it: RouteScreen for AppRoute.Chapter.
 * What it calls next: ReaderViewModel for the chapter, ReadingPaperPage for its paper, ReaderPage to draw it, and the Report sheet,
 * the text sheet and the question in front of a work for adults over it.
 *
 * The next chapter takes the place of this one, so Back always returns to where the reader came
 * from, however many chapters they read on.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.quotes.QuoteCardWindow
import tech.ghemotoc.ui.quotes.QuotedChapter
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__pictures__chapter__reportLabel
import tech.ghemotoc.ui.resources.library__thanks__failed
import tech.ghemotoc.ui.resources.library__thanks__notActive
import tech.ghemotoc.ui.resources.reading__likes__failed
import tech.ghemotoc.ui.resources.reading__likes__readOnly
import tech.ghemotoc.ui.resources.reading__reader__chapterBar
import tech.ghemotoc.ui.resources.reading__reader__unavailableBody
import tech.ghemotoc.ui.resources.reading__reader__unavailableTitle
import tech.ghemotoc.ui.resources.reading__unavailableHere__body
import tech.ghemotoc.ui.resources.reading__unavailableHere__title
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.story.GateActions
import tech.ghemotoc.ui.story.GateWork
import tech.ghemotoc.ui.story.StoryGate
import tech.ghemotoc.ui.story.NotInTheApp
import tech.ghemotoc.ui.story.StoryMessage
import tech.ghemotoc.ui.theme.GhemotocFixed

/** Puts another chapter in place of this one: the story's address, then the chapter's code. */
private typealias OpenChapterAt = (storySlug: String, chapterCode: String) -> Unit

/** From this width on the short side, the place is saved as read on a tablet. */
private val TabletWidth = GhemotocFixed.sideMenuFromWidth

/** What is open over the page. */
private enum class ReaderOverlay { TEXT, LANGUAGES, REPORT }

/** What opens over the page. @property show one of the sheets. @property quote the card with these words. */
private class ReaderWindows(val show: (ReaderOverlay) -> Unit, val quote: (String) -> Unit)

/**
 * The reader.
 *
 * @param storySlug the story.
 * @param chapterCode the chapter it opens on.
 * @param atPlace true to open that chapter where the reader stopped, without asking.
 * @param modifier size and padding from the frame.
 */
@Composable
fun ReaderScreen(storySlug: String, chapterCode: String, atPlace: Boolean = false, modifier: Modifier = Modifier) {
    // Another language of the story has an address of its own.
    var openSlug by rememberSaveable(storySlug) { mutableStateOf(storySlug) }
    var openCode by rememberSaveable(chapterCode) { mutableStateOf(chapterCode) }
    val address = ReaderAddress(openSlug, openCode, deviceKind())
    val open = { slug: String, code: String ->
        openSlug = slug
        openCode = code
    }
    // A new key starts the next chapter at its top, with nothing left open from the last one.
    val goesToPlace = atPlace && openSlug == storySlug && openCode == chapterCode
    key(openSlug, openCode) { ReaderForChapter(address, goesToPlace, modifier, open) }
}

/** "tablet" or "phone", the words save_reading_position() takes. */
@Composable
private fun deviceKind(): String {
    val window = LocalWindowInfo.current.containerSize
    val shortSide = with(LocalDensity.current) { minOf(window.width, window.height).toDp() }
    return if (shortSide >= TabletWidth) "tablet" else "phone"
}

/** One chapter with its page colour, from loading to its last line. */
@Composable
private fun ReaderForChapter(address: ReaderAddress, goesToPlace: Boolean, modifier: Modifier, onOpen: OpenChapterAt) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "chapter-${address.storySlug}-${address.chapterCode}") { ReaderViewModel(backend, address) }
    val reader = model.reader
    val state by reader.loader.state.collectAsStateWithLifecycle()
    // Leaving the chapter or the app saves the place at once.
    LifecycleResumeEffect(reader) {
        reader.returned()
        onPauseOrDispose { reader.leaving() }
    }
    ReadingPaperPage(modifier.noteTouches(model.minutes)) { look ->
        ReaderBody(onceSettled(state), model, address, goesToPlace, look, onOpen)
        ReaderNoticeLine(reader, Modifier.align(Alignment.BottomCenter))
    }
}

/** The state under the status bar. */
@Composable
private fun ReaderBody(
    state: ScreenState<ReaderContent>,
    model: ReaderViewModel,
    address: ReaderAddress,
    goesToPlace: Boolean,
    look: PaperLook,
    onOpen: OpenChapterAt,
) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        is ScreenState.Ready -> when (val content = state.value) {
            is ReaderContent.NotTranslated -> MissingTranslationPage(content.answer, look.pageColour) {
                content.answer.original.let { onOpen(it.slug, it.code) }
            }
            ReaderContent.NotInThisCountry -> Column {
                ScreenTopBar(background = look.pageColour)
                StoryMessage(Res.string.reading__unavailableHere__title, Res.string.reading__unavailableHere__body)
            }
            is ReaderContent.Chapter -> OpenChapter(content, model, address, goesToPlace, look, onOpen)
        }
        else -> Column {
            ScreenTopBar(background = look.pageColour)
            when {
                state is ScreenState.Loading -> PageSection {
                    LoadingPlaceholder(stringResource(Res.string.reading__reader__chapterBar)) { ReaderSkeleton() }
                }
                state == ScreenState.Problem(DataProblem.NotInTheApp) -> NotInTheApp()
                state is ScreenState.Problem && state.problem != DataProblem.NotFound ->
                    StartPage { CouldNotLoad(state.problem, failedTries, model.reader.loader::tryAgain) }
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
    model: ReaderViewModel,
    address: ReaderAddress,
    goesToPlace: Boolean,
    look: PaperLook,
    onOpen: OpenChapterAt,
) {
    val reader = model.reader
    // Saved by name, because the iPhone keeps only plain values.
    var overlayName by rememberSaveable { mutableStateOf<String?>(null) }
    var quotedWords by rememberSaveable { mutableStateOf<String?>(null) }
    var footnote by remember { mutableStateOf<TextRun.Footnote?>(null) }
    var reportedPicture by remember { mutableStateOf<ChapterPart.Picture?>(null) }
    val chapter = content.answer
    val text = readerText(content)
    val beside = besidePage(content, text, model, address)
    val windows = ReaderWindows(show = { overlayName = it.name }, quote = { quotedWords = it })
    val actions = readerActions(content, model, address, onOpen, beside, windows)
    val reportPicture = pictureReport(content) { reportedPicture = it }
    val textLook = textLook(look.settings, chapter.story.languageCode, { footnote = it }, reportPicture)

    val door = doorOf(chapter)
    if (door == ReaderDoor.OPEN && content.isMember) CountReading(model.minutes)
    when (door) {
        ReaderDoor.OPEN -> PageWithPanel(beside) {
            ReaderPage(
                content,
                text,
                textLook,
                look.pageColour,
                actions,
                look.settings.timeLeft,
                goesToPlace,
                onMoved = { percent ->
                    model.minutes.touched()
                    reader.movedTo(percent)
                },
            )
        }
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
    quotedWords?.let { words ->
        QuoteCardWindow(chapter.quoted(words, address), LocalGhemotocBackend.current.calls, onClose = { quotedWords = null })
    }
    val close = { overlayName = null }
    when (overlayName) {
        ReaderOverlay.TEXT.name ->
            TextSheet(look.settings, look.couldNotSave, textSheetActions(look, close))
        ReaderOverlay.LANGUAGES.name ->
            ReadInSheet(
                chapter,
                onOpen = { edition ->
                    model.languagePicked(chapter, edition)
                    edition.chapterCode?.let { onOpen(edition.slug, it) }
                },
                close,
            )
        ReaderOverlay.REPORT.name ->
            ReportSheet(ReportedItem(ReportableType.CHAPTER, chapter.id, reportLabel(chapter)), close)
    }
}

/** The chapter's page on the website. */
private val ReaderAddress.onTheWebsite: String get() = "${GhemotocBrand.siteUrl}/s/$storySlug/$chapterCode"

/** These words of the chapter, for the quote card. */
@Composable
private fun ChapterAnswer.quoted(words: String, address: ReaderAddress) = QuotedChapter(
    storySlug = address.storySlug,
    chapterCode = address.chapterCode,
    storyTitle = story.title,
    languageCode = story.languageCode,
    writer = shownWriter,
    link = address.onTheWebsite,
    passage = words,
)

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
    model: ReaderViewModel,
    address: ReaderAddress,
    onOpen: OpenChapterAt,
    beside: BesidePage,
    windows: ReaderWindows,
): ReaderActions {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    val slug = address.storySlug
    return ReaderActions(
        openChapter = { code -> onOpen(slug, code) },
        openText = { windows.show(ReaderOverlay.TEXT) },
        openLanguages = { windows.show(ReaderOverlay.LANGUAGES) },
        openStory = { navigator.open(AppRoute.Story(slug)) },
        openBook = { book, code -> navigator.open(if (code == null) AppRoute.Story(book) else AppRoute.Chapter(book, code)) },
        share = {
            share(address.onTheWebsite)
            // As on the website, a visitor's share isn't counted.
            if (content.isMember) model.sharing.chapterShared()
        },
        // Without an account, the website's form takes the report (DSA art. 16: anyone can report).
        report = {
            if (content.isMember) windows.show(ReaderOverlay.REPORT) else browser.openUri("${GhemotocBrand.siteUrl}/report")
        },
        like = model.reader::like,
        thank = model.reader::thank,
        comments = model.comments,
        openComments = beside.openComments ?: { navigator.open(AppRoute.ChapterComments(slug, address.chapterCode)) },
        notes = beside.notes.actions,
        passages = passageActions(content, model, beside.notes.actions, windows.quote),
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
    StoryGate(work, step, GateActions(accept = reader::answerGate, checkAge = { navigator.open(AppRoute.AgeCheck) }, goBack = navigator::back))
}

/** One line at the foot when a like didn't go through; screen readers read it out. */
@Composable
private fun ReaderNoticeLine(reader: ReaderLoader, modifier: Modifier) {
    val notice by reader.notice.collectAsStateWithLifecycle()
    val words = when (notice) {
        null -> null
        ReaderNotice.LikeNotSaved -> stringResource(Res.string.reading__likes__failed)
        ReaderNotice.LikeNotAllowed -> stringResource(Res.string.reading__likes__readOnly)
        ReaderNotice.ThanksNotSent -> stringResource(Res.string.library__thanks__failed)
        ReaderNotice.ThanksNotActive -> stringResource(Res.string.library__thanks__notActive)
    }
    Notice(words, reader::noticeShown, modifier)
}
