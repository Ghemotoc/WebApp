/*
 * A story's page: the cover, where to read on, the blurb and the chapters (APPS-HUB-2; redrawn in
 * S1-E16-18c; boards B01, B09, B11, B19, B26 and K05).
 * Who calls it: RouteScreen, for AppRoute.Story.
 * What it calls next: StoryFrame for the story and its windows; Contents, the writer's page, the
 * reader and StoryWorldRow.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.components.BandTopBar
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.hasHeadBeside
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__story
import tech.ghemotoc.ui.resources.atlas__series__reader__line
import tech.ghemotoc.ui.resources.reading__storyPage__copiedWorkNote
import tech.ghemotoc.ui.resources.reading__storyPage__notPublicYet
import tech.ghemotoc.ui.resources.reading__unavailableHere__title
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.storyworld.StoryWorldRow
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The story page.
 *
 * @param storySlug the story.
 * @param modifier size and padding from the frame.
 */
@Composable
fun StoryScreen(storySlug: String, modifier: Modifier = Modifier) {
    // Another language is the same page, so Back leaves the story and not only that language.
    var shownSlug by rememberSaveable(storySlug) { mutableStateOf(storySlug) }
    // Once: after that the reader is where they chose to be.
    var mayMove by rememberSaveable(storySlug) { mutableStateOf(true) }
    StoryFrame(
        shownSlug,
        modifier,
        bar = { content, actions ->
            BandTopBar(headColour(content?.story)) {
                if (content != null) StoryMenuButtons(content, actions)
            }
        },
        loading = { StorySkeleton() },
        page = { content, actions, around -> StoryPage(content, actions, around) },
        onOpenEdition = {
            mayMove = false
            shownSlug = it
        },
        opensOwnLanguage = mayMove,
    )
}

/** The page of a story that is there; what previews and tests draw. */
@Composable
internal fun StoryPage(content: StoryPageContent, actions: StoryActions, around: StoryAround = StoryAround()) {
    val story = content.story
    // The folded chapters stay open when the reader comes back from one of them.
    var isOpen by rememberSaveable(story.slug) { mutableStateOf(false) }
    var filters by rememberSaveable(story.slug, stateSaver = CookbookFiltersSaver) { mutableStateOf(CookbookFilters()) }
    var parts by rememberSaveable(story.slug, stateSaver = PartsShownSaver) { mutableStateOf(PartsShown()) }
    val isBeside = hasHeadBeside(windowSize())
    PageList {
        item(key = "hero") {
            StoryHero(story, actions.openWriter) {
                StoryBlurb(story, onOpenDetails = actions.openDetails, isOnBand = true)
                StoryButtons(content, actions, isBesideCover = true)
            }
        }
        if (content.hasCopiedNote) item(key = "copied-work") { CopiedWorkNote() }
        if (!story.isPublic) item(key = "not-public") { NotPublicLine() }
        if (story.editions.size > 1) item(key = "languages") { StoryLanguages(story, actions.openEdition) }
        if (!isBeside) {
            item(key = "buttons") { PageSection { StoryButtons(content, actions) } }
            item(key = "blurb") { PageSection { StoryBlurb(story, onOpenDetails = actions.openDetails) } }
        }
        val cookbook = story.cookbook
        when {
            cookbook != null ->
                cookbookChapters(cookbook, content, actions, CookbookView(filters, { filters = it }, isOpen, { isOpen = true }))
            content.missing.isNotEmpty() -> partsOnPage(content, parts, onShow = { parts = it }, onOpen = actions.openChapter)
            else -> storyChapters(content, actions, isOpen, onUnfold = { isOpen = true })
        }
        content.series?.let { line -> item(key = "series") { SeriesLineRow(line, onOpen = { actions.openSeries(line.seriesSlug) }) } }
        item(key = "story-world") { StoryWorldRow(story.slug) }
        val library = content.library
        if (content.isMember && !story.isOwner && library?.shelf == LibraryShelf.FINISHED) {
            item(key = "thanks") { PageSection(top = GhemotocSpace.section) { ThankWriter(library.thanksSent, actions.thank) } }
        }
        storyAround(around, { story.shownWriter }, actions.around)
    }
}

/** Moderators found parts copied from a published work, and every reader may know it (S1-E10-08). */
@Composable
private fun CopiedWorkNote() {
    PageSection {
        ContentCard(color = GhemotocTokens.colors.warningBg) { WindowText(stringResource(Res.string.reading__storyPage__copiedWorkNote)) }
    }
}

/** "Book 2 of Under Slănic": the way to the other books. */
@Composable
private fun SeriesLineRow(line: StorySeriesLine, onOpen: () -> Unit) {
    PageSection(top = GhemotocSpace.section) {
        LastRow { SettingRow("${stringResource(Res.string.atlas__series__reader__line, line.bookNumber)} ${line.seriesName}", onOpen) }
    }
}

/** The writer sees their story before anyone else does, and is told so. */
@Composable
private fun NotPublicLine() {
    PageSection {
        Text(
            stringResource(Res.string.reading__storyPage__notPublicYet),
            Modifier.fillMaxWidth(),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
            textAlign = TextAlign.Center,
        )
    }
}

/** A story hidden in the reader's country: its cover and one line, with nothing to open (COUNTRY-3). */
@Composable
internal fun StoryNotHere(story: StoryPageAnswer, onOpenWriter: () -> Unit) {
    PageList {
        item(key = "hero") { StoryHero(story, onOpenWriter) }
        item(key = "not-here") {
            PageSection(top = GhemotocSpace.section) {
                ContentCard { WindowText(stringResource(Res.string.reading__unavailableHere__title)) }
            }
        }
    }
}

/** Grey blocks in the shape of the cover, the button and three rows (board X39). */
@Composable
private fun StorySkeleton() {
    LoadingPlaceholder(pageName = stringResource(Res.string.appStory__story)) {
        SkeletonBlock(
            Modifier.align(Alignment.CenterHorizontally).size(GhemotocSize.coverStory, GhemotocSize.coverStory * 1.5f),
            RoundedCornerShape(GhemotocRadii.cover),
        )
        SkeletonBlock(
            Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.button),
            RoundedCornerShape(GhemotocRadii.field),
        )
        repeat(3) { SkeletonBlock(Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.placeholderRow)) }
    }
}
