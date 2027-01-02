/*
 * The world of a story as its writer shares it with readers (S1-E16-28; boards E35 to E37).
 * Who calls it: RouteScreen for AppRoute.StoryWorld; a tap on "Story world" on the story page.
 * What it calls next: StoryWorldRepository; the whole, one character or one entry.
 *
 * The database sends only what the writer opened and what belongs to chapters this reader has
 * reached. Nothing private comes to the phone, so nothing has to be hidden here.
 */
package tech.ghemotoc.ui.storyworld

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.first
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.AtlasChapter
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SharedWorld
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.pagetext.OpenPageModel
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__notShared
import tech.ghemotoc.ui.resources.appAtlas__report
import tech.ghemotoc.ui.resources.atlas__readers__previewLink
import tech.ghemotoc.ui.resources.reading__storyPage__world__areas__bible
import tech.ghemotoc.ui.story.StoryPageRepository
import tech.ghemotoc.ui.story.VisitAnswers
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.WriteSkeleton

/** What readers see. @property reached the number of the last chapter this member read, or null. */
internal data class StoryWorldContent(val world: SharedWorld, val reached: Int?)

/**
 * Where a shared Atlas is looked at.
 *
 * @property isPreview true for the writer's own "Preview as a reader": it names the chapter each
 *   waiting item waits for, and has nothing to report.
 */
internal class SharedPlace(val storySlug: String, val isPreview: Boolean = false) {
    /** The page of one character or entry in the same place. */
    fun pageOf(itemId: String): AppRoute =
        if (isPreview) AppRoute.Atlas(storySlug, AtlasPage.Preview, itemId) else AppRoute.StoryWorld(storySlug, itemId)
}

/** Something a reader can report. @property id its ID in the Atlas; @property name what the report window calls it. */
internal class ReportedPart(val id: String, val name: String)

/** The page. @param itemId one character or entry, or null for the whole. */
@Composable
internal fun StoryWorldScreen(place: SharedPlace, itemId: String?, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "story-world-${place.storySlug}-${place.isPreview}") { OpenPageModel { readStoryWorld(backend, place) } }
    val state by model.state.collectAsStateWithLifecycle()
    var reported by remember { mutableStateOf<ReportedPart?>(null) }
    val report = reportOrOpenForm { reported = it }.takeUnless { place.isPreview }
    val world = (state as? ScreenState.Ready)?.value?.world
    val character = world?.characters?.firstOrNull { it.id == itemId }
    val entry = world?.entries?.firstOrNull { it.id == itemId }
    val name = stringResource(if (place.isPreview) Res.string.atlas__readers__previewLink else Res.string.reading__storyPage__world__areas__bible)
    val title = if (itemId == null) name else character?.name ?: entry?.title
    val part = itemId?.let { id -> title?.let { ReportedPart(id, it) } }
    ListPage(
        modifier,
        bar = { if (title != null || LocalDrawsBackButton.current) ScreenTopBar(title, buttons = { if (part != null) ReportButton(part, report) }) },
    ) {
        ListPageState(state, name, model::tryAgain, { WriteSkeleton() }) { content ->
            when {
                itemId == null -> WorldTabs(content, place, report)
                character != null -> SharedCharacterPage(character, content.world, place)
                entry != null -> SharedEntryPage(entry, content.world, place)
                // No longer shared, or it waits for a later chapter.
                else -> StartPage { StartMessage(stringResource(Res.string.appAtlas__notShared)) }
            }
        }
    }
    reported?.let { ReportSheet(ReportedItem(ReportableType.ATLAS_ITEM, it.id, it.name), onClose = { reported = null }) }
}

/** The shared Atlas, and for a member how far they have read. */
private suspend fun readStoryWorld(backend: GhemotocBackend, place: SharedPlace): DataResult<StoryWorldContent> {
    val storySlug = place.storySlug
    if (place.isPreview) return backend.readerView.preview(storySlug).map { StoryWorldContent(it, reached = null) }
    return backend.storyWorld.shared(storySlug).map { world ->
        val isMember = backend.session.signInState.first { it != SignInState.Checking } == SignInState.SignedIn
        // Only a line above the list: without it the page still says everything else.
        val library = if (isMember) StoryPageRepository(backend.calls, VisitAnswers.current).library(storySlug) else null
        val lastRead = (library as? DataResult.Success)?.value?.place
        StoryWorldContent(world, lastRead?.takeIf { it.kind == AtlasChapter.NUMBERED }?.kindNumber)
    }
}

/** Opens the report window; without an account, the website's form (DSA art. 16: anyone can report). */
@Composable
private fun reportOrOpenForm(onReport: (ReportedPart) -> Unit): (ReportedPart) -> Unit {
    val browser = LocalUriHandler.current
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsStateWithLifecycle(SignInState.Checking)
    return { part -> if (signIn == SignInState.SignedIn) onReport(part) else browser.openUri("${GhemotocBrand.siteUrl}/report") }
}

/** The flag. A screen reader hears what it reports, because a list has several. @param onReport null where nothing can be reported. */
@Composable
internal fun ReportButton(part: ReportedPart, onReport: ((ReportedPart) -> Unit)?) {
    if (onReport == null) return
    IconButton(
        GhemotocIcons.Flag,
        stringResource(Res.string.appAtlas__report, part.name),
        onClick = { onReport(part) },
        tint = GhemotocTokens.colors.meta,
    )
}
