/*
 * The small parts Log in and Join free share (APPS-3f).
 * Who calls it: LogInPage, JoinPage and JoinOutcomes.
 * What it calls next: the shared fields and buttons in ui/components.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.LabelledField
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.auth__signIn__hidePasswordLabel
import tech.ghemotoc.ui.resources.auth__signIn__linkCard__sendAgainIn
import tech.ghemotoc.ui.resources.auth__signIn__showPasswordLabel
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocTokens
import kotlin.time.Clock
import kotlin.time.Duration.Companion.seconds
import kotlin.time.Instant

/** The page's heading; screen readers can jump to it. */
@Composable
internal fun PageHeading(text: String) {
    Text(
        text,
        modifier = Modifier.semantics { heading() },
        style = MaterialTheme.typography.headlineMedium,
        color = GhemotocTokens.colors.heading,
    )
}

/** A line of page text. */
@Composable
internal fun PageText(text: String) {
    Text(text, style = MaterialTheme.typography.bodyMedium, color = GhemotocTokens.colors.body)
}

/**
 * The email field.
 *
 * @param autofill what the phone's password manager fills in or saves here: the address is what
 *   people log in with, so on Join free it is saved as the account's name.
 */
@Composable
internal fun EmailField(
    label: String,
    value: String,
    onChange: (String) -> Unit,
    autofill: ContentType,
    fieldModifier: Modifier = Modifier,
    problem: String? = null,
    onDone: (() -> Unit)? = null,
) {
    val keyboard = KeyboardOptions(
        autoCorrectEnabled = false,
        keyboardType = KeyboardType.Email,
        imeAction = if (onDone == null) ImeAction.Next else ImeAction.Done,
    )
    LabelledField(
        label,
        value,
        onChange,
        fieldModifier = fieldModifier,
        typing = FieldTyping(keyboard, onDone, autofill),
        problem = problem,
    )
}

/**
 * The password field with its Show button.
 *
 * @param autofill Password on Log in; NewPassword on Join free, where the phone offers a strong one.
 * @param onDone what the keyboard's corner key does, or null to move to the next field.
 */
@Composable
internal fun PasswordField(
    label: String,
    value: String,
    onChange: (String) -> Unit,
    autofill: ContentType,
    fieldModifier: Modifier = Modifier,
    problem: String? = null,
    hint: String? = null,
    onDone: (() -> Unit)? = null,
) {
    var isShown by remember { mutableStateOf(false) }
    val keyboard = KeyboardOptions(
        autoCorrectEnabled = false,
        keyboardType = KeyboardType.Password,
        imeAction = if (onDone == null) ImeAction.Next else ImeAction.Done,
    )
    val look = if (isShown) VisualTransformation.None else PasswordVisualTransformation()
    LabelledField(
        label,
        value,
        onChange,
        fieldModifier = fieldModifier,
        typing = FieldTyping(keyboard, onDone, autofill, look),
        problem = problem,
        hint = hint,
        trailing = { ShowPasswordButton(isShown) { isShown = !isShown } },
    )
}

/** The eye at the end of a password field. */
@Composable
private fun ShowPasswordButton(isShown: Boolean, onToggle: () -> Unit) {
    val name = if (isShown) Res.string.auth__signIn__hidePasswordLabel else Res.string.auth__signIn__showPasswordLabel
    IconButton(onClick = onToggle) {
        Icon(
            if (isShown) GhemotocIcons.EyeOff else GhemotocIcons.Eye,
            contentDescription = stringResource(name),
            tint = GhemotocTokens.colors.heading,
        )
    }
}

/** "Already a member? Log in": a question and the way there, wrapping at large text. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun OtherWay(question: String, link: String, onOpen: () -> Unit) {
    FlowRow(
        Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        itemVerticalAlignment = Alignment.CenterVertically,
    ) {
        PageText(question)
        LinkButton(link, onOpen)
    }
}

/** Sends an email again; while it is too early the button counts down and rests. */
@Composable
internal fun SendAgainButton(text: String, canSendAgainAt: Instant?, isBusy: Boolean, onSend: () -> Unit) {
    val secondsLeft = secondsUntil(canSendAgainAt)
    val shown = if (secondsLeft == 0) {
        text
    } else {
        stringResource(Res.string.auth__signIn__linkCard__sendAgainIn, clockText(secondsLeft))
    }
    QuietButton(shown, onSend, Modifier.fillMaxWidth(), isResting = isBusy || secondsLeft > 0)
}

/** The whole seconds until [end], counting down on screen; 0 once it has passed. */
@Composable
internal fun secondsUntil(end: Instant?): Int {
    var secondsLeft by remember(end) { mutableIntStateOf(secondsBetween(Clock.System.now(), end)) }
    LaunchedEffect(end) {
        while (secondsLeft > 0) {
            delay(1.seconds)
            secondsLeft = secondsBetween(Clock.System.now(), end)
        }
    }
    return secondsLeft
}

/** Seconds from [now] to [end], rounded up so the button never wakes too early; 0 when passed. */
internal fun secondsBetween(now: Instant, end: Instant?): Int {
    if (end == null || end <= now) return 0
    return ((end - now).inWholeMilliseconds + 999).div(1_000).toInt()
}

/** Seconds as "0:42". */
internal fun clockText(seconds: Int): String = "${seconds / 60}:${(seconds % 60).toString().padStart(2, '0')}"
