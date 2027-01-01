/*
 * New terms over a text that wasn't sent (S1-E16-37). The member typed something, pressed Send and
 * the account may not post: when that is because the terms changed, a window says so instead of an
 * error. What was typed stays where it is, and only Send sends it.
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
 * What is known about a refusal.
 *
 * @property hidesRefusal true while the reason is looked for, and when it was the new terms: the
 *   screen then shows no error.
 */
internal class TermsCheck(val hidesRefusal: Boolean, val state: TermsState, val flow: TermsFlow)

/**
 * Put it on a screen that sends something, with a [TermsWindow] after the screen's own windows.
 *
 * @param place names the screen, so two of them don't share one window.
 * @param isRefused the last try was refused because this account can't post now.
 * @param isSending a try is on its way; the next refusal asks again.
 */
@Composable
internal fun termsCheck(place: String, isRefused: Boolean, isSending: Boolean): TermsCheck {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val flow = viewModel(key = "terms-$place-$language") { TermsViewModel(backend, language) }.flow
    val state by flow.state.collectAsStateWithLifecycle()
    LaunchedEffect(isRefused, isSending) {
        if (isSending) flow.startOver() else if (isRefused) flow.askWhy()
    }
    return TermsCheck(hidesRefusal = isRefused && state.reason != RefusalReason.Other, state, flow)
}

/** The window, only while new terms wait for a yes. */
@Composable
internal fun TermsWindow(check: TermsCheck) {
    val state = check.state
    if (state.waiting.isEmpty()) return
    WindowPage(
        termsTitle(state.waiting),
        check.flow::close,
        // The yes closes the window. The member reads the text once more and presses Send.
        buttons = { AcceptButton(state) { check.flow.accept(state.waiting) } },
        problem = if (state.hasFailed) stringResource(Res.string.legal__update__failed) else null,
    ) {
        termsChanges(state.waiting).forEach { WindowText(it) }
        WindowText(stringResource(Res.string.legal__update__body))
        LinkLine { ReadChangesLink(state.waiting) }
    }
}
