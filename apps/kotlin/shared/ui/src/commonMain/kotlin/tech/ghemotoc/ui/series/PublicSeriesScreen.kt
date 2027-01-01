/*
 * The page of a series for its readers: two covers, where to read on and the books in order
 * (S1-E16-39; board B20; the website's PublicSeriesPage).
 * Who calls it: RouteScreen, for AppRoute.Series; the line under a story's chapters opens it.
 * What it calls next: PublicSeriesViewModel; the reader, the story pages, the writer's page and the
 * characters and places through LocalAppNavigator; the Report sheet and the Block dialog.
 */
package tech.ghemotoc.ui.series

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withStyle
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BandTopBar
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.headTop
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.BlockDialog
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__series__chapters
import tech.ghemotoc.ui.resources.atlas__series__reader__blockWriter
import tech.ghemotoc.ui.resources.atlas__series__reader__books
import tech.ghemotoc.ui.resources.atlas__series__reader__booksLabel
import tech.ghemotoc.ui.resources.atlas__series__reader__continueBook
import tech.ghemotoc.ui.resources.atlas__series__reader__continueBookNamed
import tech.ghemotoc.ui.resources.atlas__series__reader__notFound
import tech.ghemotoc.ui.resources.atlas__series__reader__readAgain
import tech.ghemotoc.ui.resources.atlas__series__reader__reportShort
import tech.ghemotoc.ui.resources.atlas__series__reader__reportShortEnd
import tech.ghemotoc.ui.resources.atlas__series__reader__share__button
import tech.ghemotoc.ui.resources.atlas__series__reader__startBook
import tech.ghemotoc.ui.resources.atlas__series__reader__startReading
import tech.ghemotoc.ui.resources.people__follow__failed
import tech.ghemotoc.ui.resources.people__follow__followSeries
import tech.ghemotoc.ui.resources.people__follow__followingSeries
import tech.ghemotoc.ui.resources.people__follow__readOnly
import tech.ghemotoc.ui.resources.reading__storyPage__world__areas__bible
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.stories.chapterNameInSentence
import tech.ghemotoc.ui.stories.completionName
import tech.ghemotoc.ui.stories.keptTogether
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.ratingName
import tech.ghemotoc.ui.story.StoryLibrary
import tech.ghemotoc.ui.story.shelfName
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The board draws two covers side by side. */
private const val COVERS_SHOWN = 2

/** What is open over the page. */
private enum class SeriesOverlay { REPORT, BLOCK }

/** What a tap on the page can do. */
class PublicSeriesActions(
    val openStep: (SeriesStep) -> Unit,
    val openStory: (storySlug: String) -> Unit,
    val openWriter: () -> Unit,
    val openWorld: (storySlug: String) -> Unit,
    val follow: (Boolean) -> Unit,
    val share: () -> Unit,
    val report: () -> Unit,
    val block: () -> Unit,
)

/** The page, connected to the database. @param seriesSlug the series' address. */
@Composable
fun PublicSeriesScreen(seriesSlug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val series = viewModel(key = "public-series-$seriesSlug") { PublicSeriesViewModel(backend, seriesSlug) }.series
    val state by series.loader.state.collectAsStateWithLifecycle()
    val notice by series.notice.collectAsStateWithLifecycle()
    val content = (state as? ScreenState.Ready)?.value
    // Saved by name, because the iPhone keeps only plain values.
    var overlayName by rememberSaveable { mutableStateOf<String?>(null) }
    val actions = seriesActions(seriesSlug, series, content) { overlayName = it.name }

    // Back from a chapter, the main button has moved on.
    LifecycleResumeEffect(series) {
        series.loader.refreshQuietly()
        onPauseOrDispose { }
    }
    Box(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        Column(Modifier.fillMaxSize()) {
            BandTopBar(GhemotocTokens.colors.cardLilac) { if (content != null) SeriesMenuButtons(content, actions) }
            SeriesBody(state, actions, series.loader::tryAgain)
        }
        Notice(noticeWords(notice), series::noticeShown, Modifier.align(Alignment.BottomCenter))
    }
    if (content != null) SeriesWindow(overlayName, content.answer, onClose = { overlayName = null })
}

/** Ties each action to the loader, the navigator, the share menu or a window. */
@Composable
private fun seriesActions(
    seriesSlug: String,
    series: PublicSeriesLoader,
    content: PublicSeriesContent?,
    onOverlay: (SeriesOverlay) -> Unit,
): PublicSeriesActions {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val share = rememberShareText()
    return PublicSeriesActions(
        // Continue opens where the reader stopped; a book from its start has no place to go to.
        openStep = { navigator.open(AppRoute.Chapter(it.book.slug, it.opens, atPlace = it is SeriesStep.Continue)) },
        openStory = { navigator.open(AppRoute.Story(it)) },
        openWriter = { content?.let { navigator.open(AppRoute.Writer(it.answer.writer.handle)) } },
        openWorld = { navigator.open(AppRoute.StoryWorld(it)) },
        follow = series::follow,
        share = { share("${GhemotocBrand.siteUrl}/series/$seriesSlug") },
        // A report from the app needs an account; without one the website's form takes it
        // (DSA art. 16: anyone can report).
        report = {
            if (content?.isMember == true) onOverlay(SeriesOverlay.REPORT) else browser.openUri("${GhemotocBrand.siteUrl}/report")
        },
        block = { onOverlay(SeriesOverlay.BLOCK) },
    )
}

/** The state under the bar. */
@Composable
private fun SeriesBody(state: ScreenState<PublicSeriesContent>, actions: PublicSeriesActions, onTryAgain: () -> Unit) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        ScreenState.Loading -> PageSection { Column { RowsSkeleton() } }
        // A series that isn't there answers NotFound, so the loader never sends Empty.
        ScreenState.Empty -> SeriesGone()
        is ScreenState.Problem ->
            if (state.problem == DataProblem.NotFound) SeriesGone() else StartPage { CouldNotLoad(state.problem, failedTries, onTryAgain) }
        is ScreenState.Ready -> PublicSeriesPage(state.value, actions)
    }
}

/** Hidden, blocked, gone or rated for older readers; the page doesn't say which. */
@Composable
private fun SeriesGone() = StartPage { StartMessage(stringResource(Res.string.atlas__series__reader__notFound), isWholePage = true) }

/** The page of a series that is there; what previews and tests draw. */
@Composable
internal fun PublicSeriesPage(content: PublicSeriesContent, actions: PublicSeriesActions) {
    val answer = content.answer
    val step = seriesStep(content)
    PageList {
        item(key = "head") { SeriesHead(answer, actions.openWriter) }
        if (step != null) {
            item(key = "button") {
                PageSection { ButtonGroup { MainButton(stepWords(step), { actions.openStep(step) }) } }
            }
        }
        item(key = "books") {
            PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.atlas__series__reader__booksLabel)) }
        }
        pageRows(answer.books.zip(content.libraries), key = { (book, _) -> book.storyId }) { (book, library) ->
            BookRow(book, library, onOpen = { actions.openStory(book.slug) })
        }
        answer.inEveryBook?.let { shared ->
            item(key = "world") {
                PageSection(top = GhemotocSpace.section) {
                    LastRow {
                        SettingRow(
                            stringResource(Res.string.reading__storyPage__world__areas__bible),
                            onOpen = { actions.openWorld(shared.atlasStorySlug) },
                        )
                    }
                }
            }
        }
    }
}

/** The first two covers side by side on the lilac band, then the name and the facts. */
@Composable
private fun SeriesHead(answer: PublicSeriesAnswer, onOpenWriter: () -> Unit) {
    val writer = coverWriterName(answer.writer.handle, answer.writer.penName.orEmpty())
    Column(
        Modifier
            .fillMaxWidth()
            .background(GhemotocTokens.colors.cardLilac)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = GhemotocSpace.headEdge, end = GhemotocSpace.headEdge, top = headTop(), bottom = GhemotocSpace.headFoot),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            // The titles stand in the list below, so the covers say nothing themselves.
            val shown = answer.books.take(COVERS_SHOWN)
            val covers = coversForRow(shown.map { it.coverSource })
            shown.zip(covers).forEach { (book, cover) -> StoryCover(book.title, writer, cover, GhemotocSize.coverShelf) }
        }
        Text(
            answer.series.name,
            Modifier.padding(top = GhemotocSpace.large).semantics { heading() },
            style = GhemotocText.titleStory,
            color = GhemotocTokens.colors.onCard,
            textAlign = TextAlign.Center,
        )
        SeriesFacts(answer, writer, onOpenWriter)
    }
}

/** "inkwolf · 2 books · Young Adult"; the whole line opens the writer's page, because a name alone is too low to tap. */
@Composable
private fun SeriesFacts(answer: PublicSeriesAnswer, writer: String, onOpenWriter: () -> Unit) {
    val count = answer.books.size
    val facts = metaLine(
        pluralStringResource(Res.plurals.atlas__series__reader__books, count, count).keptTogether(),
        ratingName(seriesRating(answer.books))?.let { stringResource(it) }?.keptTogether(),
    )
    val line = buildAnnotatedString {
        withStyle(SpanStyle(fontWeight = FontWeight.SemiBold, textDecoration = TextDecoration.Underline)) { append(writer) }
        append(FACT_DOT + facts)
    }
    Box(
        Modifier.clickable(role = Role.Button, onClick = onOpenWriter).heightIn(min = GhemotocSize.touch).padding(horizontal = GhemotocSpace.small),
        contentAlignment = Alignment.Center,
    ) {
        FactsText(line, style = GhemotocText.meta, color = GhemotocTokens.colors.onCard, textAlign = TextAlign.Center)
    }
}

/** "1. The Salt Mine Choir", its chapters and state, and at the end the reader's shelf. */
@Composable
private fun BookRow(book: PublicSeriesBook, library: StoryLibrary?, onOpen: () -> Unit) = TitleRow(
    "${book.bookNumber}. ${book.title}",
    metaLine(
        pluralStringResource(Res.plurals.atlas__series__chapters, book.chapterCount, book.chapterCount),
        completionName(book.completionStatus)?.let { stringResource(it) },
    ),
    onOpen,
    languageCode = book.languageCode,
    end = library?.shelf?.let { RowEnd(stringResource(shelfName(it))) },
)

/** "Continue book 2, chapter 14", "Start reading", "Start book 2" or "Read again". */
@Composable
private fun stepWords(step: SeriesStep): String {
    val book = step.book.bookNumber
    return when (step) {
        is SeriesStep.ReadAgain -> stringResource(Res.string.atlas__series__reader__readAgain)
        is SeriesStep.Start ->
            if (book == 1) stringResource(Res.string.atlas__series__reader__startReading) else stringResource(Res.string.atlas__series__reader__startBook, book)
        is SeriesStep.Continue -> {
            val number = step.target.kindNumber
            if (number != null) {
                stringResource(Res.string.atlas__series__reader__continueBook, book, number)
            } else {
                stringResource(Res.string.atlas__series__reader__continueBookNamed, book, stringResource(chapterNameInSentence(step.target.kind)))
            }
        }
    }
}

/** Share and the three dots; the writer can't follow, report or block themselves, so they have no menu. */
@Composable
private fun SeriesMenuButtons(content: PublicSeriesContent, actions: PublicSeriesActions) {
    IconButton(GhemotocIcons.Share, stringResource(Res.string.atlas__series__reader__share__button), onClick = actions.share)
    if (content.answer.isMine) return
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        MoreOptionsButton { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            content.isFollowing?.let { isFollowing ->
                val words = if (isFollowing) Res.string.people__follow__followingSeries else Res.string.people__follow__followSeries
                MenuLine(stringResource(words), close, isPicked = isFollowing) { actions.follow(!isFollowing) }
            }
            val report = "${stringResource(Res.string.atlas__series__reader__reportShort)} ${stringResource(Res.string.atlas__series__reader__reportShortEnd)}"
            MenuLine(report, close, onPick = actions.report)
            if (content.isMember) {
                MenuLine("${stringResource(Res.string.atlas__series__reader__blockWriter)} @${content.answer.writer.handle}", close, onPick = actions.block)
            }
        }
    }
}

/** The window that is open, if any. */
@Composable
private fun SeriesWindow(overlayName: String?, answer: PublicSeriesAnswer, onClose: () -> Unit) {
    val navigator = LocalAppNavigator.current
    when (SeriesOverlay.entries.firstOrNull { it.name == overlayName }) {
        null -> Unit
        SeriesOverlay.REPORT -> ReportSheet(ReportedItem(ReportableType.STORY_SERIES, answer.series.id, answer.series.name), onClose)
        SeriesOverlay.BLOCK -> BlockDialog(
            handle = answer.writer.handle,
            onClose = onClose,
            onBlocked = {
                onClose()
                navigator.back()
            },
        )
    }
}

/** The line for each notice. */
@Composable
private fun noticeWords(notice: SeriesNotice?): String? = when (notice) {
    null -> null
    SeriesNotice.NotSaved -> stringResource(Res.string.people__follow__failed)
    SeriesNotice.NotAllowed -> stringResource(Res.string.people__follow__readOnly)
}
