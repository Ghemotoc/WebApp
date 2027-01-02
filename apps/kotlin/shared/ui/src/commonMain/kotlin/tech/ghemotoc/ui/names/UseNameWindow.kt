/*
 * A name becomes a character in one of the writer's stories (S1-E16-83; boards D39 and D39b).
 * Who calls it: "Use this name" and "Use" on every page of names.
 * What it calls next: create_story_character() through AtlasRepository; then the character's page in the Story Atlas.
 * Somebody without a story starts one here, and the name waits in the window.
 */
package tech.ghemotoc.ui.names

import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.atlas.AtlasPageModel
import tech.ghemotoc.ui.atlas.FIRST_ROLE
import tech.ghemotoc.ui.atlas.LONGEST_NAME
import tech.ghemotoc.ui.atlas.failureWords
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.ownstory.rememberNewStory
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__characters__createFailed
import tech.ghemotoc.ui.resources.atlas__characters__nameRequired
import tech.ghemotoc.ui.resources.names__use__create
import tech.ghemotoc.ui.resources.names__use__name
import tech.ghemotoc.ui.resources.names__use__noStory
import tech.ghemotoc.ui.resources.names__use__pickAnother
import tech.ghemotoc.ui.resources.names__use__startStory
import tech.ghemotoc.ui.resources.names__use__story
import tech.ghemotoc.ui.resources.names__use__title
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Opens the window with a name; a visitor joins first. */
@Composable
internal fun rememberUseName(): (String) -> Unit {
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    val navigator = LocalAppNavigator.current
    var used by rememberSaveable { mutableStateOf<String?>(null) }
    used?.let { name -> UseNameWindow(name, onClose = { used = null }) }
    return { name -> if (signIn == SignInState.SignedOut) navigator.open(AppRoute.Join) else used = name }
}

/** The window once the writer's stories are here. */
@Composable
private fun UseNameWindow(name: String, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "use-name") { AtlasPageModel(backend) { backend.writing.stories() } }
    val state by model.loader.state.collectAsStateWithLifecycle()
    var typed by rememberSaveable(name) { mutableStateOf(name) }
    var isMissing by rememberSaveable { mutableStateOf(false) }
    var picked by rememberSaveable { mutableStateOf<String?>(null) }
    val close = {
        model.failureSeen()
        onClose()
    }
    val field = @Composable {
        NameField(typed, isMissing) {
            typed = it
            isMissing = false
        }
    }
    when (val shown = state) {
        is ScreenState.Ready -> {
            // The story worked on last comes first and is the one chosen.
            val stories = shown.value.sortedByDescending { it.editedAt }
            val story = stories.firstOrNull { it.slug == picked } ?: stories.firstOrNull()
            if (story == null) {
                NoStoryYet(field, close, onMade = model.loader::reloadAfterChange)
            } else {
                PickStory(StoriesToPick(stories, story) { picked = it.slug }, model, close, field) {
                    isMissing = typed.isBlank()
                    typed.trim().ifEmpty { null }
                }
            }
        }
        is ScreenState.Problem -> WindowPage(stringResource(Res.string.names__use__title), close) {
            CouldNotLoad(shown.problem, rememberFailedTries(shown), model.loader::tryAgain)
        }
        ScreenState.Loading, ScreenState.Empty -> WindowPage(stringResource(Res.string.names__use__title), close) {
            LoadingPlaceholder(stringResource(Res.string.names__use__title)) { RowsSkeleton() }
        }
    }
}

/** The name, which the writer can still change. */
@Composable
private fun NameField(typed: String, isMissing: Boolean, onType: (String) -> Unit) = TextField(
    stringResource(Res.string.names__use__name),
    typed,
    onValueChange = { onType(it.take(LONGEST_NAME)) },
    problem = stringResource(Res.string.atlas__characters__nameRequired).takeIf { isMissing },
)

/** The writer's stories and the one that is chosen. */
private class StoriesToPick(val stories: List<MyStory>, val picked: MyStory, val pick: (MyStory) -> Unit)

/** The stories, and the button that makes the character. @param readName the name, or null while the field is empty. */
@Composable
private fun PickStory(
    choice: StoriesToPick,
    model: AtlasPageModel<List<MyStory>>,
    onClose: () -> Unit,
    field: @Composable () -> Unit,
    readName: () -> String?,
) {
    val atlas = LocalGhemotocBackend.current.atlas
    val navigator = LocalAppNavigator.current
    val saving by model.saving.collectAsStateWithLifecycle()
    val create = {
        readName()?.let { name ->
            val slug = choice.picked.slug
            model.save({ atlas.addCharacter(slug, name, FIRST_ROLE) }) { id ->
                onClose()
                navigator.open(AppRoute.Atlas(slug, AtlasPage.Character, id))
            }
        }
        Unit
    }
    WindowPage(
        stringResource(Res.string.names__use__title),
        onClose,
        buttons = {
            MainButton(stringResource(Res.string.names__use__create), create, isResting = saving.isBusy)
            QuietButton(stringResource(Res.string.names__use__pickAnother), onClose)
        },
        problem = failureWords(saving.failure, Res.string.atlas__characters__createFailed),
    ) {
        field()
        SettingsGroup(stringResource(Res.string.names__use__story), modifier = Modifier.padding(top = GhemotocSpace.large)) {
            row { ChoiceRows(choice.stories, choice.picked, nameOf = { it.title }, onPick = choice.pick) }
        }
    }
}

/** A character needs a story; the new one is made over this window, and the name is still here after it. */
@Composable
private fun NoStoryYet(field: @Composable () -> Unit, onClose: () -> Unit, onMade: () -> Unit) {
    val newStory = rememberNewStory(onOpen = { onMade() })
    WindowPage(
        stringResource(Res.string.names__use__title),
        onClose,
        buttons = {
            MainButton(stringResource(Res.string.names__use__startStory), newStory.open)
            QuietButton(stringResource(Res.string.names__use__pickAnother), onClose)
        },
    ) {
        field()
        Text(
            stringResource(Res.string.names__use__noStory),
            Modifier.padding(top = GhemotocSpace.medium),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
        )
    }
}
