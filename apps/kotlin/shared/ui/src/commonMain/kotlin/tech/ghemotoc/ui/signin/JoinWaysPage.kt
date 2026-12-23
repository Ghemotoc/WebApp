/*
 * Join free, first page: Google, Apple or an email address (S1-E16-21; board X02).
 * Who calls it: JoinPage. JoinPage draws its Terms line too, above the form's button.
 * What it calls next: CompanySignInFlow for a company, JoinFlow for the email form.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSignIn__continueWithEmail
import tech.ghemotoc.ui.resources.auth__signUp__heading
import tech.ghemotoc.ui.resources.auth__signUp__terms__after
import tech.ghemotoc.ui.resources.auth__signUp__terms__before
import tech.ghemotoc.ui.resources.auth__signUp__terms__middle
import tech.ghemotoc.ui.resources.auth__signUp__terms__privacyLink
import tech.ghemotoc.ui.resources.auth__signUp__terms__termsLink
import tech.ghemotoc.ui.resources.joinPrompt__dialog__haveAccount
import tech.ghemotoc.ui.resources.joinPrompt__dialog__logIn
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The page.
 *
 * @param onEmail opens the email form.
 * @param onLogIn opens Log in.
 */
@Composable
internal fun JoinWaysPage(company: CompanySignInFlow, modifier: Modifier, onEmail: () -> Unit, onLogIn: () -> Unit) {
    val state by company.state.collectAsStateWithLifecycle()
    FormPage(stringResource(Res.string.auth__signUp__heading), modifier) {
        CompanyButtons(company) {
            QuietButton(
                stringResource(Res.string.appSignIn__continueWithEmail),
                onEmail,
                isResting = state.isBusy,
                icon = GhemotocIcons.Mail,
            )
        }
        TermsLine()
        OtherWay(
            stringResource(Res.string.joinPrompt__dialog__haveAccount),
            stringResource(Res.string.joinPrompt__dialog__logIn),
            onLogIn,
        )
    }
}

/** "By joining you agree to the Terms. The Privacy notice explains…", with both as links. */
@Composable
internal fun TermsLine() {
    val look = TextLinkStyles(
        SpanStyle(color = GhemotocTokens.colors.link, textDecoration = TextDecoration.Underline),
    )
    val before = stringResource(Res.string.auth__signUp__terms__before)
    val terms = stringResource(Res.string.auth__signUp__terms__termsLink)
    val middle = stringResource(Res.string.auth__signUp__terms__middle)
    val privacy = stringResource(Res.string.auth__signUp__terms__privacyLink)
    val after = stringResource(Res.string.auth__signUp__terms__after)
    Text(
        buildAnnotatedString {
            append("$before ")
            withLink(LinkAnnotation.Url(legalPage("terms"), look)) { append(terms) }
            append("$middle ")
            withLink(LinkAnnotation.Url(legalPage("privacy"), look)) { append(privacy) }
            append(" $after")
        },
        Modifier.fillMaxWidth(),
        style = GhemotocText.meta.centered(),
        color = GhemotocTokens.colors.body,
    )
}

/** A legal page on the website; it opens in the reader's language by itself. */
internal fun legalPage(slug: String): String = "${GhemotocBrand.siteUrl}/legal/$slug"
