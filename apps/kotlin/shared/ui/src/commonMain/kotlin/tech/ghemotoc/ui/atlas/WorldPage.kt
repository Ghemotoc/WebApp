/*
 * The story world: places, things and rules, section by section (S1-E16-28; boards E27 and E38).
 * Who calls it: AtlasScreen; with a section, for one part of a book of poems.
 * What it calls next: AtlasRepository.world() and addEntry(); the page of one entry.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasWorld
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.WorldSection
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
import tech.ghemotoc.ui.resources.atlas__bible__entry__section
import tech.ghemotoc.ui.resources.atlas__bible__entry__title
import tech.ghemotoc.ui.resources.atlas__bible__heading
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param sectionId the only section to show, or null for every one. */
@Composable
internal fun WorldPage(storySlug: String, sectionId: String?, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-world-$storySlug") { AtlasPageModel(backend) { backend.atlas.world(storySlug) } }
    val state by model.loader.state.collectAsStateWithLifecycle()
    var isAdding by rememberSaveable { mutableStateOf(false) }
    val heading = stringResource(Res.string.atlas__bible__heading)
    val only = (state as? ScreenState.Ready)?.value?.sections?.firstOrNull { it.id == sectionId }
    val title = if (only == null) heading else sectionName(only.preset, only.name)
    val add = stringResource(Res.string.atlas__bible__contents__newEntryName)
    AtlasFrame(
        model,
        title,
        heading,
        modifier,
        buttons = { IconButton(GhemotocIcons.Plus, add, onClick = { isAdding = true }) },
    ) { world ->
        val shown = if (only == null) world.sections.sortedBy { it.position } else listOf(only)
        val filled = shown.filter { section -> world.entries.any { it.sectionId == section.id } }
        if (filled.isEmpty()) {
            StartPage { StartMessage(stringResource(Res.string.atlas__bible__contents__noEntries)) { MainButton(add, onClick = { isAdding = true }) } }
        } else {
            PageList { filled.forEach { section -> entriesOf(section, world, storySlug, hasHeading = only == null) } }
        }
        if (isAdding && shown.isNotEmpty()) NewEntryWindow(shown, storySlug, model, onClose = { isAdding = false })
    }
}

/** One section with its entries. */
private fun LazyListScope.entriesOf(section: WorldSection, world: AtlasWorld, storySlug: String, hasHeading: Boolean) {
    if (hasHeading) item(key = section.id) { PageSection { SectionTitle(sectionName(section.preset, section.name)) } }
    pageRows(world.entries.filter { it.sectionId == section.id }, key = { it.id }) { entry ->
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
private fun NewEntryWindow(sections: List<WorldSection>, storySlug: String, model: AtlasPageModel<AtlasWorld>, onClose: () -> Unit) {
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
