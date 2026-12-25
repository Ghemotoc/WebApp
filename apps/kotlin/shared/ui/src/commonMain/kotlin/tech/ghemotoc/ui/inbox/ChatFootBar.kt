/*
 * What stands at the foot of a chat: the field, the answers to a request, or the line that says why
 * nothing can be sent (S1-E16-23; boards E13 and E13e).
 * Who calls it: ChatScreen.
 * What it calls next: ChatLoader, and Settings > Messages.
 *
 * The database decides which one it is; chatFoot() only reads its answer.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardCapitalization
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.BottomBar
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MainIconButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__message
import tech.ghemotoc.ui.resources.appLibrary__delete
import tech.ghemotoc.ui.resources.inbox__request__accept
import tech.ghemotoc.ui.resources.inbox__request__acceptName
import tech.ghemotoc.ui.resources.inbox__request__failed
import tech.ghemotoc.ui.resources.messages__chat__adultsOff
import tech.ghemotoc.ui.resources.messages__chat__composerLabel
import tech.ghemotoc.ui.resources.messages__chat__missing
import tech.ghemotoc.ui.resources.messages__chat__noThanksAgain
import tech.ghemotoc.ui.resources.messages__chat__noThanksReply
import tech.ghemotoc.ui.resources.messages__chat__notTaking
import tech.ghemotoc.ui.resources.messages__chat__send
import tech.ghemotoc.ui.resources.messages__chat__waiting
import tech.ghemotoc.ui.resources.messages__failures__not_found
import tech.ghemotoc.ui.resources.messages__failures__not_taking
import tech.ghemotoc.ui.resources.messages__failures__refused
import tech.ghemotoc.ui.resources.messages__failures__too_many
import tech.ghemotoc.ui.resources.messages__failures__unreachable
import tech.ghemotoc.ui.resources.messages__settings__change
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How far the field grows before the text scrolls inside it. */
private const val MOST_LINES = 5

/** The foot. */
@Composable
internal fun ChatFootBar(chat: ChatAnswer, writing: ChatWriting, loader: ChatLoader) = BottomBar {
    val name = chat.shownName
    when (chatFoot(chat)) {
        ChatFoot.Write -> WriteField(name, writing, loader)
        ChatFoot.AnswerRequest -> RequestButtons(name, writing, loader)
        ChatFoot.AdultsOff -> AdultsOffLine(name)
        ChatFoot.SaidNoThanks -> SaidNoThanksLine(name, chat.askAgainFrom)
        ChatFoot.Waiting -> FootLine(stringResource(Res.string.messages__chat__waiting, name))
        ChatFoot.NotTaking -> FootLine(stringResource(Res.string.messages__chat__notTaking, name))
    }
}

/** The field and Send, with what went wrong above them. */
@Composable
private fun WriteField(name: String, writing: ChatWriting, loader: ChatLoader) {
    val problem = writing.failure?.let { failureWords(it) }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        if (problem != null) ProblemLine(problem)
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.Bottom) {
            FieldBox(
                writing.text,
                loader::type,
                spokenName = stringResource(Res.string.messages__chat__composerLabel, name),
                modifier = Modifier.weight(1f),
                typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)),
                problem = problem,
                placeholder = stringResource(Res.string.appInbox__message),
                maxLines = MOST_LINES,
                isLocked = writing.isSaving,
            )
            MainIconButton(GhemotocIcons.Send, stringResource(Res.string.messages__chat__send), loader::send, isResting = writing.isSaving)
        }
    }
}

/** Why the message didn't go. */
@Composable
private fun failureWords(failure: SendFailure): String = when (failure.reason) {
    SendFailure.Reason.Empty -> stringResource(Res.string.messages__chat__missing)
    SendFailure.Reason.NotTaking -> stringResource(Res.string.messages__failures__not_taking)
    SendFailure.Reason.Refused -> stringResource(Res.string.messages__failures__refused)
    SendFailure.Reason.NotFound -> stringResource(Res.string.messages__failures__not_found)
    SendFailure.Reason.TooMany -> stringResource(Res.string.messages__failures__too_many, failure.minutes ?: 0)
    SendFailure.Reason.Unreachable -> stringResource(Res.string.messages__failures__unreachable)
}

/** Accept and Delete; No thanks is in the chat's menu. */
@Composable
private fun RequestButtons(name: String, writing: ChatWriting, loader: ChatLoader) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        if (writing.hasAnswerFailed) ProblemLine(stringResource(Res.string.inbox__request__failed))
        ButtonGroup {
            MainButton(
                stringResource(Res.string.inbox__request__accept),
                onClick = { loader.answerRequest(RequestAnswer.Accept) },
                spokenText = stringResource(Res.string.inbox__request__acceptName, name),
                isResting = writing.isSaving,
            )
            QuietButton(
                stringResource(Res.string.appLibrary__delete),
                onClick = { loader.answerRequest(RequestAnswer.Delete) },
                isResting = writing.isSaving,
            )
        }
    }
}

/** The member's own setting stops the chat; Change opens it. */
@Composable
private fun AdultsOffLine(name: String) {
    val navigator = LocalAppNavigator.current
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        FootLine(stringResource(Res.string.messages__chat__adultsOff, name))
        LinkButton(
            stringResource(Res.string.messages__settings__change),
            onClick = { navigator.open(AppRoute.SettingsPart(SettingsPage.Messages)) },
        )
    }
}

/** Their kind reply, and from which day another request is possible. */
@Composable
private fun SaidNoThanksLine(name: String, askAgainFrom: String?) {
    val again = askAgainFrom?.let { Instant.parseOrNull(it) }
        ?.let { stringResource(Res.string.messages__chat__noThanksAgain, longDate(it)) }
    FootLine(listOfNotNull(stringResource(Res.string.messages__chat__noThanksReply, name), again).joinToString(" "))
}

/** One line in the field's place. */
@Composable
private fun FootLine(text: String) = CenteredHint(text, Modifier.padding(vertical = GhemotocSpace.small))
