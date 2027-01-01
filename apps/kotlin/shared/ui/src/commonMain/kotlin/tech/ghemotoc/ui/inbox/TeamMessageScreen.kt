/*
 * A message from the team (S1-E16-69; on the website TeamMessagePanel, story S1-E10-41).
 * Who calls it: RouteScreen, from its row in the Inbox or from the link in the email.
 * What it calls next: TeamMessageLoader; an address in the message opens in the browser.
 *
 * The bar says only "Message from the team": the words stand on this page and nowhere else, because
 * somebody else may see the screen (PRIVACY, 1 January 2027). It never says who reported, or that
 * anybody did.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.decisions.dayText
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.teamMessage__confirm
import tech.ghemotoc.ui.resources.teamMessage__delete
import tech.ghemotoc.ui.resources.teamMessage__deleteFailed
import tech.ghemotoc.ui.resources.teamMessage__gone
import tech.ghemotoc.ui.resources.teamMessage__heading
import tech.ghemotoc.ui.resources.teamMessage__keep
import tech.ghemotoc.ui.resources.teamMessage__kept
import tech.ghemotoc.ui.resources.teamMessage__question
import tech.ghemotoc.ui.resources.teamMessage__sent
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param noteId the notification the message came with. */
@Composable
internal fun TeamMessageScreen(noteId: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val message = viewModel(key = "team-message-$noteId") { TeamMessageViewModel(backend, noteId) }.message
    val state by message.loader.state.collectAsStateWithLifecycle()
    val deleting by message.deleting.collectAsStateWithLifecycle()
    var isAsking by rememberSaveable { mutableStateOf(false) }

    LaunchedEffect(deleting.hasLeft) { if (deleting.hasLeft) navigator.back() }
    val title = stringResource(Res.string.teamMessage__heading)
    SettingsFrame(title, modifier) {
        if (state == ScreenState.Problem(DataProblem.NotFound)) {
            StartMessage(stringResource(Res.string.teamMessage__gone))
        } else {
            LibraryPage(state, title, message.loader::tryAgain, { SettingsSkeleton() }, signedOut = { InboxSignedOut() }) {
                TeamMessage(it, onDelete = { isAsking = true })
            }
        }
    }
    if (isAsking) {
        DeleteMessageWindow(deleting, message::delete) {
            message.forgetFailure()
            isAsking = false
        }
    }
}

/** The day, the words, how long they are kept and the button that deletes them. */
@Composable
private fun TeamMessage(message: TeamMessageAnswer, onDelete: () -> Unit) {
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        dayText(message.sentAt)?.let { HintLine(stringResource(Res.string.teamMessage__sent, it)) }
        MessageWords(message.words)
        HintLine(stringResource(Res.string.teamMessage__kept))
        QuietButton(stringResource(Res.string.teamMessage__delete), onDelete)
    }
}

/** The words with their line breaks. They can be selected, so a helpline's number can be copied. */
@Composable
private fun MessageWords(words: String) {
    val linkLook = TextLinkStyles(SpanStyle(GhemotocTokens.colors.link, textDecoration = TextDecoration.Underline))
    val text = buildAnnotatedString {
        splitLinks(words).forEach { part ->
            if (part.isLink) withLink(LinkAnnotation.Url(part.text, linkLook)) { append(part.text) } else append(part.text)
        }
    }
    SelectionContainer { Text(text, style = GhemotocText.long, color = GhemotocTokens.colors.body) }
}

/** Asks first, because a deleted message can't come back. */
@Composable
private fun DeleteMessageWindow(deleting: TeamMessageDeleting, onDelete: () -> Unit, onClose: () -> Unit) = WindowPage(
    stringResource(Res.string.teamMessage__question),
    onClose,
    buttons = {
        MainButton(stringResource(Res.string.teamMessage__confirm), onDelete, isResting = deleting.isSaving)
        QuietButton(stringResource(Res.string.teamMessage__keep), onClose)
    },
) {
    if (deleting.hasFailed) ProblemLine(stringResource(Res.string.teamMessage__deleteFailed))
}
