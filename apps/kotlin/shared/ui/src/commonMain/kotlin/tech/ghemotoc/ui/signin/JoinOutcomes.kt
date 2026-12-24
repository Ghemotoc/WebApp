/*
 * The pages after the Join free form: the link is on its way, or joining isn't possible
 * (APPS-3f; board X04 and the website's AgeRefusal and ClosedCountryNotice).
 * Who calls it: JoinPage.
 * What it calls next: JoinFlow to send the link again.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MessagePage
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SmallLine
import tech.ghemotoc.ui.components.onOwnLine
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSignIn__changeEmail
import tech.ghemotoc.ui.resources.appSignIn__confirmHelp
import tech.ghemotoc.ui.resources.appSignIn__logInAfter
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__heading__AU
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__heading__BR
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__heading__GB
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__heading__other
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__lead__AU
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__lead__BR
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__lead__GB
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__lead__other
import tech.ghemotoc.ui.resources.auth__signUp__closedCountry__opensLater
import tech.ghemotoc.ui.resources.auth__signUp__refusal__adultsOnly
import tech.ghemotoc.ui.resources.auth__signUp__refusal__heading
import tech.ghemotoc.ui.resources.auth__signUp__refusal__readWhoCanJoin
import tech.ghemotoc.ui.resources.auth__signUp__refusal__under13
import tech.ghemotoc.ui.resources.auth__signUp__refusal__underMarketAge
import tech.ghemotoc.ui.resources.auth__signUp__refusal__yourCountry
import tech.ghemotoc.ui.resources.auth__signUp__sent__body
import tech.ghemotoc.ui.resources.auth__signUp__sent__heading
import tech.ghemotoc.ui.resources.auth__signUp__sent__resend
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize

/** Draws a [step] after the form. */
@Composable
internal fun JoinOutcome(step: JoinStep, state: JoinState, flow: JoinFlow, modifier: Modifier, onLogIn: () -> Unit) {
    when (step) {
        JoinStep.Ways, JoinStep.Form -> Unit
        is JoinStep.EmailSent -> EmailSentStep(step.email, state, flow, modifier, onLogIn)
        is JoinStep.ClosedCountry -> ClosedCountryStep(step.country, modifier)
        JoinStep.Under13 -> RefusedStep(stringResource(Res.string.auth__signUp__refusal__under13), modifier)
        JoinStep.AdultsOnly -> RefusedStep(stringResource(Res.string.auth__signUp__refusal__adultsOnly), modifier)
        is JoinStep.UnderCountryAge -> RefusedStep(
            stringResource(
                Res.string.auth__signUp__refusal__underMarketAge,
                GhemotocBrand.productName,
                "${step.age}",
                stringResource(Res.string.auth__signUp__refusal__yourCountry),
            ),
            modifier,
        )
    }
}

/** The link is on its way; it opens on the website, so logging in here comes after it. */
@Composable
private fun EmailSentStep(email: String, state: JoinState, flow: JoinFlow, modifier: Modifier, onLogIn: () -> Unit) {
    MessagePage(
        stringResource(Res.string.auth__signUp__sent__heading),
        modifier,
        line = onOwnLine(email, stringResource(Res.string.auth__signUp__sent__body, email)),
        note = stringResource(Res.string.appSignIn__confirmHelp),
    ) {
        EmailOnItsWayButtons(
            stringResource(Res.string.auth__signUp__sent__resend),
            state.canSendAgainAt,
            state.isBusy,
            flow::resendLink,
        )
        state.message?.let { message ->
            val words = stringResource(textFor(message))
            if (message == JoinMessage.SentAgain) SaidAloud(words) else ProblemLine(words)
        }
        LinkLine {
            LinkButton(stringResource(Res.string.appSignIn__changeEmail), flow::changeEmail, isResting = state.isBusy)
            LinkButton(stringResource(Res.string.appSignIn__logInAfter), onLogIn)
        }
    }
}

/** Good news, read out when it appears. */
@Composable
private fun SaidAloud(text: String) = SmallLine(text, Modifier.semantics { liveRegion = LiveRegionMode.Polite })

/** Joining from this country waits for the age check (Robert, 10 Dec 2026). */
@Composable
private fun ClosedCountryStep(country: String?, modifier: Modifier) {
    val opensLater = stringResource(Res.string.auth__signUp__closedCountry__opensLater)
    MessagePage(stringResource(closedHeading(country)), modifier, line = "${stringResource(closedLead(country))} $opensLater")
}

/** The age rules said no; the answers are gone already. */
@Composable
private fun RefusedStep(reason: String, modifier: Modifier) {
    val website = LocalUriHandler.current
    MessagePage(stringResource(Res.string.auth__signUp__refusal__heading), modifier, line = reason) {
        LinkButton(
            stringResource(Res.string.auth__signUp__refusal__readWhoCanJoin),
            onClick = { website.openUri(legalPage("terms")) },
        )
    }
}

/** The country by name, or general words for any other. */
private fun closedHeading(country: String?): StringResource = when (country) {
    "GB" -> Res.string.auth__signUp__closedCountry__heading__GB
    "AU" -> Res.string.auth__signUp__closedCountry__heading__AU
    "BR" -> Res.string.auth__signUp__closedCountry__heading__BR
    else -> Res.string.auth__signUp__closedCountry__heading__other
}

/** Which law asks for the check. */
private fun closedLead(country: String?): StringResource = when (country) {
    "GB" -> Res.string.auth__signUp__closedCountry__lead__GB
    "AU" -> Res.string.auth__signUp__closedCountry__lead__AU
    "BR" -> Res.string.auth__signUp__closedCountry__lead__BR
    else -> Res.string.auth__signUp__closedCountry__lead__other
}

/** Grey blocks where the four questions will be. */
@Composable
internal fun JoinSkeleton() {
    repeat(4) {
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.fieldTall), RoundedCornerShape(GhemotocRadii.field))
    }
}
