/*
 * New terms over a text that wasn't sent (S1-E16-37). The member typed something, pressed Send and
 * the account may not post: when that is because the terms changed, a window says so, and the yes
 * sends the text at once. What was typed stays where it is.
 * Who calls it: comments, notes, forum posts, new threads, messages and Publish.
 * What it calls next: TermsFlow, which asks the database only after a refusal.
 */
package tech.ghemotoc.ui.terms

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.legal__update__body
import tech.ghemotoc.ui.resources.legal__update__failed
import tech.ghemotoc.ui.signin.LinkLine
import tech.ghemotoc.ui.story.interfaceLanguage

/**
 * Put it on a screen that sends something.
 *
 * @param place names the screen, so two of them don't share one window.
 * @param isRefused the last try was refused because this account can't post now.
 * @param isSending a try is on its way; the next refusal asks again.
 * @param sendAgain sends the same text once more, after the yes.
 */
@Composable
internal fun TermsBeforePosting(place: String, isRefused: Boolean, isSending: Boolean, sendAgain: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val flow = viewModel(key = "terms-$place-$language") { TermsViewModel(backend, language) }.flow
    val state by flow.state.collectAsStateWithLifecycle()
    LaunchedEffect(isRefused, isSending) { if (isRefused && !isSending) flow.askWhy() }
    if (state.waiting.isEmpty()) return
    WindowPage(
        termsTitle(state.waiting),
        flow::close,
        buttons = { AcceptButton(state) { flow.accept(state.waiting, sendAgain) } },
        problem = if (state.hasFailed) stringResource(Res.string.legal__update__failed) else null,
    ) {
        termsChanges(state.waiting).forEach { WindowText(it) }
        WindowText(stringResource(Res.string.legal__update__body))
        LinkLine { ReadChangesLink(state.waiting) }
    }
}
