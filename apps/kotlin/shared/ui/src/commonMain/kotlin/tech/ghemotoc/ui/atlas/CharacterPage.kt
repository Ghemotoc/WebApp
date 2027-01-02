/*
 * One character: the groups of their sheet, their relationships and whether readers see them
 * (S1-E16-28; boards E23 and E24), with their picture and the writer's own details (S1-E16-41).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository; CharacterGroups, CharacterPictureWindow,
 * CharacterDetailsWindow and RelationshipWindow.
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
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCast
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.PlanVisibility
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.map
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.components.HeadingWithLink
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__bible__entry__more
import tech.ghemotoc.ui.resources.atlas__characters__delete__button
import tech.ghemotoc.ui.resources.atlas__characters__delete__confirm
import tech.ghemotoc.ui.resources.atlas__characters__delete__failed
import tech.ghemotoc.ui.resources.atlas__characters__delete__keep
import tech.ghemotoc.ui.resources.atlas__characters__heading
import tech.ghemotoc.ui.resources.atlas__characters__name
import tech.ghemotoc.ui.resources.atlas__characters__nameRequired
import tech.ghemotoc.ui.resources.atlas__characters__picture__heading
import tech.ghemotoc.ui.resources.atlas__connections__add__heading
import tech.ghemotoc.ui.resources.atlas__connections__heading
import tech.ghemotoc.ui.resources.atlas__connections__list__none
import tech.ghemotoc.ui.resources.atlas__fieldsSection__heading
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.resources.atlas__readers__item__characterHint
import tech.ghemotoc.ui.resources.atlas__readers__item__heading
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.manageChapters__rename
import tech.ghemotoc.ui.resources.manageChapters__save
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What the page shows. @property visibility what readers see of the story. */
internal data class CharacterContent(val cast: AtlasCast, val visibility: PlanVisibility)

/** The window that is open. */
private enum class CharacterWindow { Rename, Picture, Details, Delete, Group, Relationship }

/** The page. */
@Composable
internal fun CharacterPage(storySlug: String, characterId: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-character-$characterId") {
        AtlasPageModel(backend) {
            backend.atlas.cast(storySlug).then { cast -> backend.readerView.visibility(storySlug).map { CharacterContent(cast, it) } }
        }
    }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val saving by model.saving.collectAsStateWithLifecycle()
    var window by rememberSaveable { mutableStateOf<CharacterWindow?>(null) }
    var groupKey by rememberSaveable { mutableStateOf("") }
    val character = (state as? ScreenState.Ready)?.value?.cast?.characters?.firstOrNull { it.id == characterId }
    val lines = listOf(
        stringResource(Res.string.manageChapters__rename) to { window = CharacterWindow.Rename },
        stringResource(Res.string.atlas__characters__picture__heading) to { window = CharacterWindow.Picture },
        stringResource(Res.string.atlas__fieldsSection__heading) to { window = CharacterWindow.Details },
        stringResource(Res.string.atlas__characters__delete__button) to { window = CharacterWindow.Delete },
    )
    AtlasFrame(
        model,
        character?.name,
        stringResource(Res.string.atlas__characters__heading),
        modifier,
        notice = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed).takeIf { window == null },
        buttons = { if (character != null) ItemMenu(stringResource(Res.string.atlas__bible__entry__more, character.name), lines) },
    ) { content ->
        if (character == null) {
            ItemGone(model.loader::tryAgain)
        } else {
            val edit = { group: SheetGroup ->
                groupKey = group.place.key
                window = CharacterWindow.Group
            }
            CharacterSheet(character, content, model, edit, onAdd = { window = CharacterWindow.Relationship })
            window?.let { OpenWindow(it, groupKey, character, content.cast, model) { window = null } }
        }
    }
}

/** The page itself, from the face to what readers see. */
@Composable
private fun CharacterSheet(
    character: AtlasCharacter,
    content: CharacterContent,
    model: AtlasPageModel<CharacterContent>,
    onEdit: (SheetGroup) -> Unit,
    onAdd: () -> Unit,
) {
    val save: SaveChange = { change -> model.save(change) }
    PageList {
        item(key = "face") { PageSection { CharacterHead(character, firstChapterOf(character, content.cast)) } }
        sheetGroups(content.cast).forEach { group ->
            item(key = group.place.key) { GroupOnSheet(group, character) { onEdit(group) } }
        }
        relationshipRows(character, content.cast, content.cast.story.slug, onAdd)
        item(key = "readers") {
            PageSection(top = GhemotocSpace.section) {
                val heading = stringResource(Res.string.atlas__readers__item__heading)
                val item = PlanItem(character.id, content.cast.story.slug)
                VisibilityRows(item, content.visibility, Res.string.atlas__readers__item__characterHint, save, heading)
            }
        }
        item(key = "parts") {
            PageSection(top = GhemotocSpace.section) { SheetPartRows(character.id, content.cast.details, content.visibility, save) }
        }
    }
}

/** The number of the chapter the character first appears in, or null. */
private fun firstChapterOf(character: AtlasCharacter, cast: AtlasCast): Int? =
    cast.chapters.firstOrNull { it.code == character.firstAppearance }?.position

/** Relationships as this character's own sentences; a tap opens the other person. */
private fun LazyListScope.relationshipRows(character: AtlasCharacter, cast: AtlasCast, storySlug: String, onAdd: () -> Unit) {
    val names = CastNames(cast.characters)
    val links = cast.relationships.filter { it.from == character.id || it.to == character.id }
    item(key = "relationships") {
        PageSection(top = GhemotocSpace.section) {
            Column {
                val add = stringResource(Res.string.atlas__ideas__add__button)
                val spoken = stringResource(Res.string.atlas__connections__add__heading)
                HeadingWithLink(stringResource(Res.string.atlas__connections__heading), add, spoken, onAdd)
                if (links.isEmpty()) HintLine(stringResource(Res.string.atlas__connections__list__none))
            }
        }
    }
    pageRows(links, key = { it.id }) { link ->
        val navigator = LocalAppNavigator.current
        val other = names.find(if (link.from == character.id) link.to else link.from)
        if (other != null) {
            PersonLine(other, relationshipSentence(link, character.id, names)) {
                navigator.open(AppRoute.Atlas(storySlug, AtlasPage.Character, other.id))
            }
        }
    }
}

/** The window the writer opened. @param groupKey which group of the sheet, for that window. */
@Composable
private fun OpenWindow(
    window: CharacterWindow,
    groupKey: String,
    character: AtlasCharacter,
    cast: AtlasCast,
    model: AtlasPageModel<CharacterContent>,
    onClosed: () -> Unit,
) {
    val close = {
        model.failureSeen()
        onClosed()
    }
    when (window) {
        CharacterWindow.Rename -> RenameWindow(character, model, close)
        CharacterWindow.Delete -> DeleteCharacterWindow(character, model, close)
        CharacterWindow.Picture -> CharacterPictureWindow(character, cast.story.id, model, close)
        CharacterWindow.Details -> CharacterDetailsWindow(cast.story.slug, cast.details, model, close)
        CharacterWindow.Group -> sheetGroups(cast).firstOrNull { it.place.key == groupKey }?.let { GroupWindow(it, character, model, close) }
        CharacterWindow.Relationship -> RelationshipWindow(character, cast, model, close)
    }
}

@Composable
private fun RenameWindow(character: AtlasCharacter, model: AtlasPageModel<CharacterContent>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val saving by model.saving.collectAsStateWithLifecycle()
    val words = NameWords(
        stringResource(Res.string.manageChapters__rename),
        stringResource(Res.string.atlas__characters__name),
        stringResource(Res.string.manageChapters__save),
        stringResource(Res.string.atlas__characters__nameRequired),
    )
    val problem = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed)
    NameWindow(
        words,
        character.name,
        LONGEST_NAME,
        saving,
        problem,
        onSave = { name -> model.save({ atlas.renameCharacter(character.id, name) }) { onClose() } },
        onClose = onClose,
    )
}

/** Deleting takes the character's relationships too, and nothing brings them back. */
@Composable
private fun DeleteCharacterWindow(character: AtlasCharacter, model: AtlasPageModel<CharacterContent>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val navigator = LocalAppNavigator.current
    val saving by model.saving.collectAsStateWithLifecycle()
    val words = DeleteWords(
        stringResource(Res.string.atlas__characters__delete__confirm, character.name),
        stringResource(Res.string.atlas__characters__delete__button),
        stringResource(Res.string.atlas__characters__delete__keep, character.name),
    )
    DeleteWindow(
        words,
        saving,
        failureWords(saving.failure, Res.string.atlas__characters__delete__failed),
        onDelete = {
            model.save({ atlas.deleteCharacter(character.id) }) {
                onClose()
                navigator.back()
            }
        },
        onKeep = onClose,
    )
}
