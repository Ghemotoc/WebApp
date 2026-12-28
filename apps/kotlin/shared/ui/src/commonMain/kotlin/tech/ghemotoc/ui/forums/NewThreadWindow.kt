/*
 * The window New thread (S1-E16-24; boards F04 to F04c, and F09 in a space).
 * Who calls it: ForumScreen and SpaceScreen.
 * What it calls next: NewThreadLoader; the new thread's page.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.TextFieldValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.random.Random
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.rememberDeviceNotes
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__bodyExample
import tech.ghemotoc.ui.resources.appForums__inSpace
import tech.ghemotoc.ui.resources.appForums__post
import tech.ghemotoc.ui.resources.appForums__threadTitle
import tech.ghemotoc.ui.resources.appForums__titleExample
import tech.ghemotoc.ui.resources.forums__newThread__firstPost
import tech.ghemotoc.ui.resources.forums__newThread__forum
import tech.ghemotoc.ui.resources.forums__newThread__heading
import tech.ghemotoc.ui.resources.forums__newThread__leave__body
import tech.ghemotoc.ui.resources.forums__newThread__leave__keep
import tech.ghemotoc.ui.resources.forums__newThread__leave__leave
import tech.ghemotoc.ui.resources.forums__newThread__leave__title
import tech.ghemotoc.ui.resources.forums__newThread__missingBody
import tech.ghemotoc.ui.resources.forums__newThread__missingTitle
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.terms.TermsWindow
import tech.ghemotoc.ui.terms.termsCheck
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The window. @param onClose also runs when the thread was started and opens. */
@Composable
internal fun NewThreadWindow(place: ThreadPlace, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val notes = rememberDeviceNotes()
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguage()
    // One view model for each time the window opens, or a sent thread would still be in it.
    val opening = rememberSaveable { Random.nextInt() }
    val loader = viewModel(key = "new-thread-${place.forumSlug}-$opening") { NewThreadViewModel(backend, notes, language, place) }.thread
    val state by loader.state.collectAsStateWithLifecycle()
    var isAsking by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(state.started) {
        state.started?.let {
            onClose()
            navigator.open(AppRoute.Thread(it))
        }
    }
    if (isAsking) {
        LeaveWindow(onKeep = { isAsking = false }, onLeave = onClose)
        return
    }
    WindowPage(
        stringResource(Res.string.forums__newThread__heading),
        onClose = { if (state.draft.isBlank) onClose() else isAsking = true },
        buttons = { MainButton(stringResource(Res.string.appForums__post), loader::post, isResting = state.isSaving) },
    ) {
        NewThreadForm(place, state, loader)
    }
}

/** Where it goes, the title, the first post and what the place asks for. */
@Composable
private fun NewThreadForm(place: ThreadPlace, state: NewThreadState, loader: NewThreadLoader) {
    var body by rememberSaveable(stateSaver = TextFieldValue.Saver) { mutableStateOf(TextFieldValue(state.draft.body)) }
    val refused = state.problemOf(ForumField.Form)
    val terms = termsCheck("new-thread", refused?.refusal == ForumRefusal.NotActive, state.isSaving)
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PlaceLine(place, state, loader::pickForum)
        TextField(
            stringResource(Res.string.appForums__threadTitle),
            state.draft.title,
            loader::title,
            typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Next)),
            problem = when (val problem = state.problemOf(ForumField.Title)) {
                null -> null
                ForumProblem(ForumRefusal.TitleEmpty) -> stringResource(Res.string.forums__newThread__missingTitle)
                else -> forumProblemWords(problem)
            },
            placeholder = stringResource(Res.string.appForums__titleExample),
            isLocked = state.isSaving,
        )
        PostEditor(
            stringResource(Res.string.forums__newThread__firstPost),
            body,
            onChange = {
                body = it
                if (it.text != state.draft.body) loader.body(it.text)
            },
            placeholder = stringResource(Res.string.appForums__bodyExample),
            problem = when (val problem = state.problemOf(ForumField.Body)) {
                null -> null
                ForumProblem(ForumRefusal.BodyEmpty) -> stringResource(Res.string.forums__newThread__missingBody)
                else -> forumProblemWords(problem)
            },
            isLocked = state.isSaving,
        )
        refused?.takeUnless { terms.hidesRefusal }?.let { ProblemLine(forumProblemWords(it)) }
        val asked = if (place is ThreadPlace.InSpace) place.rules.joinToString("\n") else state.hint.orEmpty()
        if (asked.isNotEmpty()) CenteredHint(asked)
    }
    TermsWindow(terms)
}

/** The forum, which can be changed, or "In Fantasy writers’ circle". */
@Composable
private fun PlaceLine(place: ThreadPlace, state: NewThreadState, onPick: (String) -> Unit) = when (place) {
    is ThreadPlace.InSpace -> CenteredHint(stringResource(Res.string.appForums__inSpace, place.name))
    is ThreadPlace.InForum -> Column {
        // Until the forums are read, the one the member came from is the only choice.
        val choices = state.forums.map { PickChoice(it.slug, it.name) }.ifEmpty { listOf(PickChoice(place.forumSlug, place.name)) }
        PickRow(stringResource(Res.string.forums__newThread__forum), choices, state.draft.forum, onPick)
        state.problemOf(ForumField.Forum)?.let { ProblemLine(forumProblemWords(it)) }
    }
}

/** "Leave without posting?" The draft stays on the phone either way. */
@Composable
private fun LeaveWindow(onKeep: () -> Unit, onLeave: () -> Unit) = WindowPage(
    stringResource(Res.string.forums__newThread__leave__title),
    onClose = onKeep,
    buttons = {
        MainButton(stringResource(Res.string.forums__newThread__leave__leave), onLeave)
        QuietButton(stringResource(Res.string.forums__newThread__leave__keep), onKeep)
    },
) { WindowText(stringResource(Res.string.forums__newThread__leave__body)) }
