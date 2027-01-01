/*
 * Why writing is off for this account, and what to do about it (S1-E16-13). The words are the
 * website's own notices.
 * Who calls it: WriteRoot and StoryChaptersScreen.
 * What it calls next: the routes FinishAccount, FinishJoining, AgeCheck and AskParent; TermsMessage for new terms.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.WritingOff
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__ageCheck__notice__action
import tech.ghemotoc.ui.resources.account__ageCheck__notice__body
import tech.ghemotoc.ui.resources.account__ageCheck__notice__heading
import tech.ghemotoc.ui.resources.account__finishAccountNotice__action
import tech.ghemotoc.ui.resources.account__finishAccountNotice__body
import tech.ghemotoc.ui.resources.account__finishAccountNotice__heading
import tech.ghemotoc.ui.resources.account__notice__action
import tech.ghemotoc.ui.resources.account__notice__body
import tech.ghemotoc.ui.resources.account__notice__heading
import tech.ghemotoc.ui.resources.account__parentConsent__notice__action
import tech.ghemotoc.ui.resources.account__parentConsent__notice__body
import tech.ghemotoc.ui.resources.account__parentConsent__notice__heading
import tech.ghemotoc.ui.resources.account__sanction__suspension__body
import tech.ghemotoc.ui.resources.account__sanction__suspension__title
import tech.ghemotoc.ui.resources.account__waitlist__holding__heading
import tech.ghemotoc.ui.resources.appWrite__off__decision
import tech.ghemotoc.ui.resources.appWrite__off__staffBody
import tech.ghemotoc.ui.resources.appWrite__off__staffTitle
import tech.ghemotoc.ui.resources.appWrite__off__suspendedTitle
import tech.ghemotoc.ui.resources.appWrite__off__waitlistBody
import tech.ghemotoc.ui.resources.legal__update__body
import tech.ghemotoc.ui.terms.TermsMessage
import tech.ghemotoc.ui.terms.termsTitle

/**
 * One reason in words.
 *
 * @property action the button's words, or null when only time helps.
 * @property route the app's own page for the step, or null.
 */
private class OffWords(
    val title: String,
    val body: String,
    val action: StringResource? = null,
    val route: AppRoute? = null,
)

/** The message, with the way out when there is one. @param modifier the room around it on a page with a list. @param tile the icon over it on Write itself. @param onSolved writing is on again. */
@Composable
internal fun WritingOffMessage(reason: WritingOff, modifier: Modifier = Modifier, tile: ImageVector? = null, onSolved: () -> Unit) {
    if (reason is WritingOff.TermsToAccept) return TermsMessage(reason.updates, modifier, tile, onAccepted = onSolved)
    val words = wordsFor(reason)
    val navigator = LocalAppNavigator.current
    val button: (@Composable ColumnScope.() -> Unit)? = words.action?.let { action ->
        {
            ButtonGroup {
                MainButton(
                    stringResource(action),
                    onClick = { words.route?.let(navigator::open) },
                )
            }
        }
    }
    StartMessage(words.title, words.body, modifier, tile = tile, buttons = button)
}

@Composable
private fun wordsFor(reason: WritingOff): OffWords = when (reason) {
    // TermsMessage draws these with the buttons for the yes.
    is WritingOff.TermsToAccept -> OffWords(termsTitle(reason.updates), stringResource(Res.string.legal__update__body))
    WritingOff.AccountUnfinished -> OffWords(
        stringResource(Res.string.account__finishAccountNotice__heading),
        stringResource(Res.string.account__finishAccountNotice__body),
        Res.string.account__finishAccountNotice__action,
        AppRoute.FinishAccount,
    )
    is WritingOff.Suspended -> suspendedWords(reason.until)
    WritingOff.ReadOnlyAccount -> OffWords(
        stringResource(Res.string.appWrite__off__staffTitle),
        stringResource(Res.string.appWrite__off__staffBody),
    )
    WritingOff.OnWaitingList -> OffWords(
        stringResource(Res.string.account__waitlist__holding__heading),
        stringResource(Res.string.appWrite__off__waitlistBody),
    )
    WritingOff.AgeCheckNeeded -> OffWords(
        stringResource(Res.string.account__ageCheck__notice__heading),
        stringResource(Res.string.account__ageCheck__notice__body),
        Res.string.account__ageCheck__notice__action,
        AppRoute.AgeCheck,
    )
    WritingOff.ParentNeeded -> OffWords(
        stringResource(Res.string.account__parentConsent__notice__heading),
        stringResource(Res.string.account__parentConsent__notice__body),
        Res.string.account__parentConsent__notice__action,
        AppRoute.AskParent,
    )
    WritingOff.UsernameMissing -> OffWords(
        stringResource(Res.string.account__notice__heading),
        stringResource(Res.string.account__notice__body),
        Res.string.account__notice__action,
        AppRoute.FinishJoining,
    )
}

/** Until when, or only that writing is off when the end isn't known. */
@Composable
private fun suspendedWords(until: String?): OffWords {
    val end = until?.let { Instant.parseOrNull(it) }
    val body = stringResource(Res.string.account__sanction__suspension__body)
    val title = when (end) {
        null -> stringResource(Res.string.appWrite__off__suspendedTitle)
        else -> stringResource(Res.string.account__sanction__suspension__title, longDate(end))
    }
    return OffWords(title, body, Res.string.appWrite__off__decision, AppRoute.SettingsPart(SettingsPage.ReportsAndDecisions))
}
