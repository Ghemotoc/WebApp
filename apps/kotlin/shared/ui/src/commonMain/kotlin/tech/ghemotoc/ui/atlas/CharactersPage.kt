/*
 * The characters of a story (S1-E16-28; board E22).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository.cast() and addCharacter(); the page of one character.
 */
package tech.ghemotoc.ui.atlas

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
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__characters__createFailed
import tech.ghemotoc.ui.resources.atlas__characters__details__addConfirm
import tech.ghemotoc.ui.resources.atlas__characters__glance__none
import tech.ghemotoc.ui.resources.atlas__characters__heading
import tech.ghemotoc.ui.resources.atlas__characters__name
import tech.ghemotoc.ui.resources.atlas__characters__nameRequired
import tech.ghemotoc.ui.resources.atlas__characters__newCharacter
import tech.ghemotoc.ui.resources.atlas__characters__roleLabel
import tech.ghemotoc.ui.resources.names__use__findName
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize

/** The role a new character starts with, as on the website. */
internal const val FIRST_ROLE = "supporting"

/** The page. */
@Composable
internal fun CharactersPage(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-characters-$storySlug") { AtlasPageModel(backend) { backend.atlas.cast(storySlug) } }
    var isAdding by rememberSaveable { mutableStateOf(false) }
    val title = stringResource(Res.string.atlas__characters__heading)
    val add = stringResource(Res.string.atlas__characters__newCharacter)
    AtlasFrame(
        model,
        title,
        title,
        modifier,
        buttons = { IconButton(GhemotocIcons.Plus, add, onClick = { isAdding = true }) },
    ) { cast ->
        if (cast.characters.isEmpty()) {
            StartPage { StartMessage(stringResource(Res.string.atlas__characters__glance__none)) { MainButton(add, onClick = { isAdding = true }) } }
        } else {
            PageList { pageRows(cast.characters, key = { it.id }) { CharacterRow(it, storySlug) } }
        }
        if (isAdding) NewCharacterWindow(storySlug, model, onClose = { isAdding = false })
    }
}

/** The face, the name and a line about them. */
@Composable
private fun CharacterRow(character: AtlasCharacter, storySlug: String) {
    val navigator = LocalAppNavigator.current
    val route = AppRoute.Atlas(storySlug, AtlasPage.Character, character.id)
    RowTo(route) { PersonLine(character, characterLine(character)) { navigator.open(route) } }
}

/**
 * A character in any list, for the writer and for readers.
 *
 * @param after what stands at the end of the row.
 * @param under what stands under the line.
 */
@Composable
internal fun PersonLine(
    character: AtlasCharacter,
    line: String,
    after: @Composable () -> Unit = {},
    under: @Composable () -> Unit = {},
    onOpen: () -> Unit,
) {
    ListRow(
        character.name,
        line.ifEmpty { null },
        titleLook(),
        onOpen,
        before = { CharacterFace(character, GhemotocSize.portraitRow) },
        after = after,
        under = under,
    )
}

/** Name and role; the new character's page opens after it. */
@Composable
private fun NewCharacterWindow(storySlug: String, model: AtlasPageModel<AtlasCast>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val navigator = LocalAppNavigator.current
    val saving by model.saving.collectAsStateWithLifecycle()
    var role by rememberSaveable { mutableStateOf(FIRST_ROLE) }
    val title = stringResource(Res.string.atlas__characters__newCharacter)
    val close = {
        model.failureSeen()
        onClose()
    }
    NameWindow(
        NameWords(
            title,
            stringResource(Res.string.atlas__characters__name),
            stringResource(Res.string.atlas__characters__details__addConfirm),
            stringResource(Res.string.atlas__characters__nameRequired),
        ),
        start = "",
        LONGEST_NAME,
        saving,
        failureWords(saving.failure, Res.string.atlas__characters__createFailed),
        onSave = { name ->
            model.save({ atlas.addCharacter(storySlug, name, role) }) { id ->
                close()
                navigator.open(AppRoute.Atlas(storySlug, AtlasPage.Character, id))
            }
        },
        onClose = close,
    ) {
        // Somebody without a name in mind finds one and comes back with it (S1-E16-83).
        LinkButton(stringResource(Res.string.names__use__findName), {
            close()
            navigator.open(AppRoute.CharacterNames())
        })
        val roles = characterRoles.map { PickChoice(it, roleName(it)) }
        LastRow { PickRow(stringResource(Res.string.atlas__characters__roleLabel), roles, role) { role = it } }
    }
}
