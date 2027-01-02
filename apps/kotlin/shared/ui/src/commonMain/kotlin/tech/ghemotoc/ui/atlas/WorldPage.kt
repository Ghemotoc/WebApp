/*
 * The story world: places, things and rules, section by section (S1-E16-28; boards E27 and E38),
 * with what readers see of each section (S1-E16-106) and the window that manages them (S1-E16-114).
 * Who calls it: AtlasScreen; with a section, for one part of a book of poems.
 * What it calls next: AtlasRepository.world() and addEntry(); ReadersWindow and SectionsWindow; the page of one entry.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasWorld
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.PlanVisibility
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.WorldSection
import tech.ghemotoc.data.map
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__titleMissing
import tech.ghemotoc.ui.resources.atlas__bible__contents__createFailed
import tech.ghemotoc.ui.resources.atlas__bible__contents__newEntryName
import tech.ghemotoc.ui.resources.atlas__bible__contents__noEntries
import tech.ghemotoc.ui.resources.atlas__bible__entry__more
import tech.ghemotoc.ui.resources.atlas__bible__entry__section
import tech.ghemotoc.ui.resources.atlas__bible__entry__title
import tech.ghemotoc.ui.resources.atlas__bible__heading
import tech.ghemotoc.ui.resources.atlas__bible__sections__heading
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.resources.atlas__readers__characters__keptPrivate
import tech.ghemotoc.ui.resources.atlas__readers__item__heading
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What the page shows. @property visibility what readers see of the story. */
internal data class WorldContent(val world: AtlasWorld, val visibility: PlanVisibility)

/** Reads the sections and entries with what readers see of them. */
private suspend fun readWorld(backend: GhemotocBackend, storySlug: String): DataResult<WorldContent> =
    backend.atlas.world(storySlug).then { world -> backend.readerView.visibility(storySlug).map { WorldContent(world, it) } }

/** The page. @param sectionId the only section to show, or null for every one. */
@Composable
internal fun WorldPage(storySlug: String, sectionId: String?, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-world-$storySlug") { AtlasPageModel(backend) { readWorld(backend, storySlug) } }
    val state by model.loader.state.collectAsStateWithLifecycle()
    var isAdding by rememberSaveable { mutableStateOf(false) }
    var isManaging by rememberSaveable { mutableStateOf(false) }
    var openSectionId by rememberSaveable { mutableStateOf<String?>(null) }
    val heading = stringResource(Res.string.atlas__bible__heading)
    val only = (state as? ScreenState.Ready)?.value?.world?.sections?.firstOrNull { it.id == sectionId }
    val title = if (only == null) heading else sectionName(only.preset, only.name)
    val add = stringResource(Res.string.atlas__bible__contents__newEntryName)
    AtlasFrame(
        model,
        title,
        heading,
        modifier,
        buttons = {
            IconButton(GhemotocIcons.Plus, add, onClick = { isAdding = true })
            val manage = stringResource(Res.string.atlas__bible__sections__heading) to { isManaging = true }
            // One section has no heading of its own, so its choices stand in the bar.
            val readers = only?.let { stringResource(Res.string.atlas__readers__item__heading) to { openSectionId = it.id } }
            ItemMenu(stringResource(Res.string.atlas__bible__entry__more, title), listOfNotNull(readers, manage))
        },
    ) { content ->
        val world = content.world
        val shown = if (only == null) world.sections.sortedBy { it.position } else listOf(only)
        val filled = shown.filter { section -> world.entries.any { it.sectionId == section.id } }
        if (filled.isEmpty()) {
            StartPage { StartMessage(stringResource(Res.string.atlas__bible__contents__noEntries)) { MainButton(add, onClick = { isAdding = true }) } }
        } else {
            PageList { filled.forEach { section -> entriesOf(section, content, storySlug, onChoose = { openSectionId = section.id }.takeIf { only == null }) } }
        }
        if (isAdding && shown.isNotEmpty()) NewEntryWindow(shown, storySlug, model, onClose = { isAdding = false })
        if (isManaging) {
            SectionsWindow(
                content,
                model,
                onReaders = {
                    isManaging = false
                    openSectionId = it
                },
                onClose = { isManaging = false },
            )
        }
        world.sections.firstOrNull { it.id == openSectionId }?.let { section ->
            val name = sectionName(section.preset, section.name)
            ReadersWindow(PlanItem(section.id, storySlug), name, content.visibility, model, canWait = false) {
                model.failureSeen()
                openSectionId = null
            }
        }
    }
}

/** A section's name with its three dots, and "Kept private" under it when readers never see it. */
@Composable
private fun SectionHeading(section: WorldSection, visibility: PlanVisibility, onChoose: () -> Unit) {
    val name = sectionName(section.preset, section.name)
    Column {
        Row(verticalAlignment = Alignment.CenterVertically) {
            SectionTitle(name, Modifier.weight(1f))
            ReadersDots(name, onChoose)
        }
        if (visibility.of(section.id).isPrivate) HintLine(stringResource(Res.string.atlas__readers__characters__keptPrivate))
    }
}

/** One section with its entries. @param onChoose opens what readers see of it, or null for a page without headings. */
private fun LazyListScope.entriesOf(section: WorldSection, content: WorldContent, storySlug: String, onChoose: (() -> Unit)?) {
    if (onChoose != null) item(key = section.id) { PageSection { SectionHeading(section, content.visibility, onChoose) } }
    pageRows(content.world.entries.filter { it.sectionId == section.id }, key = { it.id }) { entry ->
        val navigator = LocalAppNavigator.current
        EntryRow(entry.title, firstLineOf(entry.body)) { navigator.open(AppRoute.Atlas(storySlug, AtlasPage.Entry, entry.id)) }
    }
}

/** An entry's title over the first line of its text. */
@Composable
internal fun EntryRow(title: String, line: String?, onOpen: () -> Unit) =
    ListRow(title, line, RowLook(GhemotocText.titleRow, GhemotocTokens.colors.heading, GhemotocText.meta, linesUnder = 1), onOpen)

/** Title and section; the new entry's page opens after it. */
@Composable
private fun NewEntryWindow(sections: List<WorldSection>, storySlug: String, model: AtlasPageModel<WorldContent>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val navigator = LocalAppNavigator.current
    val saving by model.saving.collectAsStateWithLifecycle()
    var sectionId by rememberSaveable { mutableStateOf(sections.first().id) }
    val close = {
        model.failureSeen()
        onClose()
    }
    NameWindow(
        NameWords(
            stringResource(Res.string.atlas__bible__contents__newEntryName),
            stringResource(Res.string.atlas__bible__entry__title),
            stringResource(Res.string.atlas__ideas__add__button),
            stringResource(Res.string.appAtlas__titleMissing),
        ),
        start = "",
        LONGEST_TITLE,
        saving,
        failureWords(saving.failure, Res.string.atlas__bible__contents__createFailed),
        onSave = { title ->
            model.save({ atlas.addEntry(sectionId, title) }) { id ->
                close()
                navigator.open(AppRoute.Atlas(storySlug, AtlasPage.Entry, id))
            }
        },
        onClose = close,
    ) {
        val choices = sections.map { PickChoice(it.id, sectionName(it.preset, it.name)) }
        LastRow { PickRow(stringResource(Res.string.atlas__bible__entry__section), choices, sectionId) { sectionId = it } }
    }
}
