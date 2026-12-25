/*
 * Who to write to: the people the member follows, or a username (S1-E16-23; board X28).
 * Who calls it: InboxScreen.
 * What it calls next: the route Chat, where the first message is written.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.input.ImeAction
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__nameOrUsername
import tech.ghemotoc.ui.resources.appInbox__nobodyFound
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.library__tabs__following
import tech.ghemotoc.ui.resources.messages__chat__newChat
import tech.ghemotoc.ui.resources.messages__newChat__empty
import tech.ghemotoc.ui.resources.messages__newChat__loadFailed
import tech.ghemotoc.ui.state.LoadingPlaceholder

/** The window. */
@Composable
internal fun NewChatWindow(onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val loader = viewModel(key = "new-chat") { NewChatViewModel(backend) }.people
    val state by loader.state.collectAsStateWithLifecycle()
    var typed by rememberSaveable { mutableStateOf("") }
    val open = { handle: String ->
        onClose()
        navigator.open(AppRoute.Chat(handle))
    }
    WindowPage(stringResource(Res.string.messages__chat__newChat), onClose) {
        FieldBox(
            typed,
            onValueChange = { typed = it },
            spokenName = stringResource(Res.string.appInbox__nameOrUsername),
            typing = FieldTyping(KeyboardOptions(autoCorrectEnabled = false, imeAction = ImeAction.Done)),
            placeholder = stringResource(Res.string.appInbox__nameOrUsername),
        )
        when (val now = state) {
            is ScreenState.Ready -> PeopleToWrite(now.value, typed, open)
            is ScreenState.Problem -> {
                ProblemLine(stringResource(Res.string.messages__newChat__loadFailed))
                QuietButton(stringResource(Res.string.appStates__tryAgain), loader::tryAgain)
            }
            else -> LoadingPlaceholder(stringResource(Res.string.messages__chat__newChat)) { RowsSkeleton() }
        }
    }
}

/** The people that match what is typed, and the username itself when nobody in the list has it. */
@Composable
private fun PeopleToWrite(people: List<ChatPersonAnswer>, typed: String, open: (String) -> Unit) {
    val matches = peopleMatching(people, typed)
    val handle = typedHandle(people, typed)
    Column {
        if (handle != null) {
            LastRow { PersonRow("@$handle", handle, line = null, onOpen = { open(handle) }) }
        }
        if (matches.isNotEmpty()) {
            SectionTitle(stringResource(Res.string.library__tabs__following))
            matches.forEachIndexed { index, person ->
                val row = @Composable { PersonRow(person.shownName, person.handle, line = null, onOpen = { open(person.handle) }) }
                if (index == matches.lastIndex) LastRow(row) else row()
            }
        }
        if (matches.isEmpty() && handle == null) {
            val words = if (typed.isBlank()) Res.string.messages__newChat__empty else Res.string.appInbox__nobodyFound
            WindowText(stringResource(words))
        }
    }
}
