/*
 * Continue with Google and Continue with Apple, above the email form (APPS-SOCIAL-1; board H05).
 * Who calls it: LogInPage and JoinPage.
 * What it calls next: CompanySignInFlow for each press.
 *
 * The buttons keep the companies' own logos and colours, which their brand rules ask for (DoD,
 * third-party buttons). That is why their colours are written here and not taken from our tokens.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.style.TextAlign
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInCompany
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.buttonPadding
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSignIn__company__hasAccount
import tech.ghemotoc.ui.resources.appSignIn__company__or
import tech.ghemotoc.ui.resources.appSignIn__websiteOnly
import tech.ghemotoc.ui.resources.auth__signIn__banned
import tech.ghemotoc.ui.resources.auth__signIn__tooManyAttempts
import tech.ghemotoc.ui.resources.auth__social__continueWithApple
import tech.ghemotoc.ui.resources.auth__social__continueWithGoogle
import tech.ghemotoc.ui.resources.auth__social__logInFailed
import tech.ghemotoc.ui.theme.GhemotocBrandLogos
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LocalGhemotocColors

/** How a company wants its button drawn. */
private class CompanyLook(
    val logo: ImageVector,
    val words: StringResource,
    val fill: Color,
    val ink: Color,
    val edge: Color,
    val logoTint: Color? = null,
)

/** Google's light button (Google's sign-in branding guidelines): the same by day and at night. */
private val googleLook = CompanyLook(
    logo = GhemotocBrandLogos.Google,
    words = Res.string.auth__social__continueWithGoogle,
    fill = Color.White,
    ink = Color(0xFF1F1F1F),
    edge = Color(0xFF747775),
)

/** Apple's black button, and its white one on a dark page (Human Interface Guidelines). */
private fun appleLook(isNight: Boolean): CompanyLook {
    val ink = if (isNight) Color.Black else Color.White
    val fill = if (isNight) Color.White else Color.Black
    return CompanyLook(GhemotocBrandLogos.Apple, Res.string.auth__social__continueWithApple, fill, ink, fill, ink)
}

/** The buttons with "or" under them; nothing at all while no company is switched on. */
@Composable
internal fun CompanyButtons(flow: CompanySignInFlow) {
    val state by flow.state.collectAsStateWithLifecycle()
    if (state.companies.isEmpty()) return
    val isNight = LocalGhemotocColors.current === GhemotocNightColors
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        ButtonGroup(isStacked = true) {
            for (company in state.companies) {
                val look = when (company) {
                    SignInCompany.Google -> googleLook
                    SignInCompany.Apple -> appleLook(isNight)
                }
                CompanyButton(look, isResting = state.isBusy) { flow.open(company) }
            }
        }
        state.message?.let { ProblemLine(stringResource(textFor(it))) }
        OrLine()
    }
}

/** One button; its words wrap at large text instead of being cut. */
@Composable
private fun CompanyButton(look: CompanyLook, isResting: Boolean, onClick: () -> Unit) {
    OutlinedButton(
        // It keeps its colours while it rests, because a faded logo breaks the companies' rules.
        onClick = { if (!isResting) onClick() },
        modifier = Modifier.heightIn(min = GhemotocSize.button),
        shape = RoundedCornerShape(GhemotocRadii.field),
        border = BorderStroke(GhemotocFixed.line, look.edge),
        colors = ButtonDefaults.outlinedButtonColors(containerColor = look.fill, contentColor = look.ink),
        contentPadding = buttonPadding(),
    ) {
        Image(
            look.logo,
            contentDescription = null,
            Modifier.padding(end = GhemotocSpace.medium).size(GhemotocSize.icon),
            colorFilter = look.logoTint?.let { ColorFilter.tint(it) },
        )
        Text(stringResource(look.words), style = GhemotocText.button, textAlign = TextAlign.Center)
    }
}

/** "or" between two lines: the form under it is the other way in. */
@Composable
private fun OrLine() {
    Row(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.tiny),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        val colors = GhemotocTokens.colors
        HorizontalDivider(Modifier.weight(1f), color = colors.border)
        Text(
            stringResource(Res.string.appSignIn__company__or),
            style = GhemotocText.meta,
            color = colors.meta,
        )
        HorizontalDivider(Modifier.weight(1f), color = colors.border)
    }
}

/** Each message's words. */
private fun textFor(message: CompanyMessage): StringResource = when (message) {
    CompanyMessage.HasAccount -> Res.string.appSignIn__company__hasAccount
    CompanyMessage.TooManyTries -> Res.string.auth__signIn__tooManyAttempts
    CompanyMessage.Banned -> Res.string.auth__signIn__banned
    CompanyMessage.WebsiteOnly -> Res.string.appSignIn__websiteOnly
    CompanyMessage.Failed -> Res.string.auth__social__logInFailed
}
