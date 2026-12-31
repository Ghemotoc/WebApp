/*
 * One character: look and voice, the rest of the sheet, their relationships and whether readers
 * see them (S1-E16-28; boards E23 and E24).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository; RelationshipWindow; CharacterSheet.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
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
import tech.ghemotoc.data.AtlasCast
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.map
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.atlas.moreOfSheet
import tech.ghemotoc.ui.components.HeadingWithLink
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__characterHint
import tech.ghemotoc.ui.resources.atlas__bible__entry__edit
import tech.ghemotoc.ui.resources.atlas__bible__entry__more
import tech.ghemotoc.ui.resources.atlas__characters__delete__button
import tech.ghemotoc.ui.resources.atlas__characters__delete__confirm
import tech.ghemotoc.ui.resources.atlas__characters__delete__failed
import tech.ghemotoc.ui.resources.atlas__characters__delete__keep
import tech.ghemotoc.ui.resources.atlas__characters__groups__lookAndVoice
import tech.ghemotoc.ui.resources.atlas__characters__heading
import tech.ghemotoc.ui.resources.atlas__characters__name
import tech.ghemotoc.ui.resources.atlas__characters__nameRequired
import tech.ghemotoc.ui.resources.atlas__connections__add__heading
import tech.ghemotoc.ui.resources.atlas__connections__heading
import tech.ghemotoc.ui.resources.atlas__connections__list__none
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.manageChapters__rename
import tech.ghemotoc.ui.resources.manageChapters__save
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What the page shows. @property isPrivate true when the database keeps this character from readers. */
internal data class CharacterContent(val cast: AtlasCast, val keptPrivate: Set<String>)

/** The window that is open. */
private enum class CharacterWindow { Rename, Delete, Sheet, Relationship }

/** The page. */
@Composable
internal fun CharacterPage(storySlug: String, characterId: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-character-$characterId") {
        AtlasPageModel(backend) {
            backend.atlas.cast(storySlug).then { cast -> backend.atlas.keptPrivate(storySlug).map { CharacterContent(cast, it) } }
        }
    }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val saving by model.saving.collectAsStateWithLifecycle()
    var window by rememberSaveable { mutableStateOf<CharacterWindow?>(null) }
    val character = (state as? ScreenState.Ready)?.value?.cast?.characters?.firstOrNull { it.id == characterId }
    val lines = listOf(
        stringResource(Res.string.manageChapters__rename) to { window = CharacterWindow.Rename },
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
            CharacterSheet(character, content, storySlug, model, onEdit = { window = CharacterWindow.Sheet }, onAdd = { window = CharacterWindow.Relationship })
            window?.let { OpenWindow(it, character, content.cast, model) { window = null } }
        }
    }
}

/** The page itself, from the face to the switch. */
@Composable
private fun CharacterSheet(
    character: AtlasCharacter,
    content: CharacterContent,
    storySlug: String,
    model: AtlasPageModel<CharacterContent>,
    onEdit: () -> Unit,
    onAdd: () -> Unit,
) {
    val atlas = LocalGhemotocBackend.current.atlas
    PageList {
        item(key = "face") { PageSection { CharacterHead(character, firstChapterOf(character, content.cast)) } }
        item(key = "basics") { CharacterFacts(character) }
        item(key = "look") {
            PageSection(top = GhemotocSpace.section) {
                Column {
                    val edit = stringResource(Res.string.atlas__bible__entry__edit)
                    HeadingWithLink(stringResource(Res.string.atlas__characters__groups__lookAndVoice), edit, onOpen = onEdit)
                    SheetText(character, lookAndVoice)
                }
            }
        }
        moreOfSheet(character)
        relationshipRows(character, content.cast, storySlug, onAdd)
        item(key = "private") {
            PageSection(top = GhemotocSpace.section) {
                KeepPrivateSwitch(Res.string.appAtlas__characterHint, character.id in content.keptPrivate) { isPrivate ->
                    model.save({ atlas.setKeptPrivate(character.id, isPrivate) })
                }
            }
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

/** The window the writer opened. */
@Composable
private fun OpenWindow(
    window: CharacterWindow,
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
        CharacterWindow.Sheet -> LookAndVoiceWindow(character, model, close)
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
