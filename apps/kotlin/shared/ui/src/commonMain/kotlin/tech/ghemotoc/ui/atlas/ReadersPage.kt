/*
 * "What readers see": the parts of the Atlas on the story page, and for each character the chapter
 * it shows from (S1-E16-104; board E33 and ReaderViewPage on the website, S1-E17-32).
 * Who calls it: AtlasScreen.
 * What it calls next: ReaderViewRepository; VisibilityRows and SheetPartRows in the window of one
 * character; the preview, which shows the Atlas the way readers get it.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCast
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.PlanVisibility
import tech.ghemotoc.data.SharedPart
import tech.ghemotoc.data.map
import tech.ghemotoc.data.then
import tech.ghemotoc.data.with
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__readersIntro
import tech.ghemotoc.ui.resources.atlas__readers__areas__hint
import tech.ghemotoc.ui.resources.atlas__readers__areas__hints__bible
import tech.ghemotoc.ui.resources.atlas__readers__areas__hints__characters
import tech.ghemotoc.ui.resources.atlas__readers__areas__hints__family_tree
import tech.ghemotoc.ui.resources.atlas__readers__areas__hints__relationship_map
import tech.ghemotoc.ui.resources.atlas__readers__areas__hints__timeline
import tech.ghemotoc.ui.resources.atlas__readers__areas__legend
import tech.ghemotoc.ui.resources.atlas__readers__areas__names__bible
import tech.ghemotoc.ui.resources.atlas__readers__areas__names__characters
import tech.ghemotoc.ui.resources.atlas__readers__areas__names__family_tree
import tech.ghemotoc.ui.resources.atlas__readers__areas__names__relationship_map
import tech.ghemotoc.ui.resources.atlas__readers__areas__names__timeline
import tech.ghemotoc.ui.resources.atlas__readers__characters__done
import tech.ghemotoc.ui.resources.atlas__readers__characters__heading
import tech.ghemotoc.ui.resources.atlas__readers__characters__hint
import tech.ghemotoc.ui.resources.atlas__readers__characters__none
import tech.ghemotoc.ui.resources.atlas__readers__heading
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.atlas__readers__notPublished
import tech.ghemotoc.ui.resources.atlas__readers__previewLink
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What the page shows. @property isPublished false while readers can't open the story at all. */
private data class ReadersContent(val cast: AtlasCast, val visibility: PlanVisibility, val isPublished: Boolean)

/** One part of the Atlas. @property code the database's name. @property hint what it shares. */
private enum class ReaderArea(val code: String, val title: StringResource, val hint: StringResource) {
    Characters(SharedPart.CHARACTERS, Res.string.atlas__readers__areas__names__characters, Res.string.atlas__readers__areas__hints__characters),
    Map(SharedPart.MAP, Res.string.atlas__readers__areas__names__relationship_map, Res.string.atlas__readers__areas__hints__relationship_map),
    Family(SharedPart.FAMILY, Res.string.atlas__readers__areas__names__family_tree, Res.string.atlas__readers__areas__hints__family_tree),
    World(SharedPart.WORLD, Res.string.atlas__readers__areas__names__bible, Res.string.atlas__readers__areas__hints__bible),
    Timeline(SharedPart.TIMELINE, Res.string.atlas__readers__areas__names__timeline, Res.string.atlas__readers__areas__hints__timeline),
}

/** The page. */
@Composable
internal fun ReadersPage(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-readers-$storySlug") { AtlasPageModel(backend) { readReaders(backend, storySlug) } }
    val saving by model.saving.collectAsStateWithLifecycle()
    var openId by rememberSaveable { mutableStateOf<String?>(null) }
    val title = stringResource(Res.string.atlas__readers__heading)
    val problem = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed)
    AtlasFrame(model, title, title, modifier, notice = problem.takeIf { openId == null }) { content ->
        PageList {
            item(key = "intro") { Intro(storySlug, content.isPublished) }
            item(key = "areas") {
                PageSection(top = GhemotocSpace.section) {
                    AreaSwitches(content.visibility.areas) { areas -> model.save({ backend.readerView.setAreas(storySlug, areas) }) }
                }
            }
            characterRows(content, onOpen = { openId = it })
        }
        content.cast.characters.firstOrNull { it.id == openId }?.let { character ->
            CharacterWindow(character, content, model, problem) {
                model.failureSeen()
                openId = null
            }
        }
    }
}

/** Reads the characters, the choices and whether the story is out yet. */
private suspend fun readReaders(backend: GhemotocBackend, storySlug: String): DataResult<ReadersContent> = coroutineScope {
    val cast = async { backend.atlas.cast(storySlug) }
    val visibility = async { backend.readerView.visibility(storySlug) }
    val preview = async { backend.readerView.preview(storySlug) }
    cast.await().then { people ->
        visibility.await().map { choices ->
            // Only a line under the heading needs the preview: without it the page still works.
            val isPublished = (preview.await() as? DataResult.Success)?.value?.isPublished ?: true
            ReadersContent(people, choices, isPublished)
        }
    }
}

/** How sharing works, and the way to the preview. */
@Composable
private fun Intro(storySlug: String, isPublished: Boolean) {
    val navigator = LocalAppNavigator.current
    PageSection {
        Column {
            HintLine(stringResource(Res.string.appAtlas__readersIntro))
            if (!isPublished) WindowText(stringResource(Res.string.atlas__readers__notPublished))
            LastRow {
                SettingRow(stringResource(Res.string.atlas__readers__previewLink), { navigator.open(AppRoute.Atlas(storySlug, AtlasPage.Preview)) })
            }
        }
    }
}

/** "Areas readers see". @param save gets every area that is on. */
@Composable
private fun AreaSwitches(shared: List<String>, save: (List<String>) -> Unit) {
    SettingsGroup(stringResource(Res.string.atlas__readers__areas__legend), stringResource(Res.string.atlas__readers__areas__hint)) {
        ReaderArea.entries.forEach { area ->
            row {
                SwitchRow(stringResource(area.title), stringResource(area.hint), area.code in shared, { isOn -> save(shared.with(area.code, isOn)) })
            }
        }
    }
}

/** Each character with what readers see of it, the main ones first. */
private fun LazyListScope.characterRows(content: ReadersContent, onOpen: (String) -> Unit) {
    // A role this version doesn't know stands last, so nobody is left out.
    val inOrder = content.cast.characters.sortedBy { characterRoles.indexOf(it.role).takeIf { place -> place >= 0 } ?: characterRoles.size }
    item(key = "characters") {
        PageSection(top = GhemotocSpace.section) {
            Column {
                SectionTitle(stringResource(Res.string.atlas__readers__characters__heading))
                HintLine(stringResource(if (inOrder.isEmpty()) Res.string.atlas__readers__characters__none else Res.string.atlas__readers__characters__hint))
            }
        }
    }
    pageRows(inOrder, key = { it.id }) { character ->
        PersonLine(character, readerSummary(character.id, content.cast.details, content.visibility)) { onOpen(character.id) }
    }
}

/** The choices for one character; each is saved at once. */
@Composable
private fun CharacterWindow(
    character: AtlasCharacter,
    content: ReadersContent,
    model: AtlasPageModel<ReadersContent>,
    problem: String?,
    onClose: () -> Unit,
) {
    val save: SaveChange = { change -> model.save(change) }
    WindowPage(
        character.name,
        onClose,
        buttons = { MainButton(stringResource(Res.string.atlas__readers__characters__done), onClose) },
        problem = problem,
    ) {
        VisibilityRows(PlanItem(character.id, content.cast.story.slug), content.visibility, hint = null, save)
        SheetPartRows(character.id, content.cast.details, content.visibility, save)
    }
}
