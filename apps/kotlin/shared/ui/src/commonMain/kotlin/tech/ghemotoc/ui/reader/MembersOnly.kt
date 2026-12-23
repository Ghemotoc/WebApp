/*
 * What a visitor sees in place of a chapter that only members of 18 and over may open (S1-E10-15;
 * the website's MembersOnly in AdultQuestionNotice.tsx, with the same words).
 * Who calls it: ReaderScreen, when get_chapter() says "log_in" or "check_log_in".
 * What it calls next: the routes Join and LogIn. The reader waits underneath and asks again once
 * someone has signed in, because ReaderLoader follows the sign-in state.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.adultGate__adultGate__membersOnly
import tech.ghemotoc.ui.resources.adultGate__adultGate__title
import tech.ghemotoc.ui.resources.matureGate__matureGate__checkAgeMeta
import tech.ghemotoc.ui.resources.matureGate__matureGate__lawAsks
import tech.ghemotoc.ui.resources.matureGate__matureGate__logInFirst
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * Why the text is closed, and the ways on. Back returns to the story.
 *
 * @param needsAgeCheck true where the law asks for an age check before the work opens.
 */
@Composable
internal fun MembersOnly(needsAgeCheck: Boolean) {
    Column(Modifier.verticalScroll(rememberScrollState())) {
        PageSection(top = GhemotocSpace.section) { SectionHeading(stringResource(Res.string.adultGate__adultGate__title)) }
        PageSection(top = GhemotocSpace.small) {
            Text(
                membersOnlyWords(needsAgeCheck),
                style = GhemotocText.body,
                color = GhemotocTokens.colors.body,
            )
        }
        PageSection(top = GhemotocSpace.large) { JoinOrLogIn() }
        if (needsAgeCheck) {
            PageSection(top = GhemotocSpace.medium) {
                Text(
                    stringResource(Res.string.matureGate__matureGate__checkAgeMeta),
                    style = GhemotocText.meta,
                    color = GhemotocTokens.colors.meta,
                )
            }
        }
    }
}

/** The reason: the law where the reader is, or the platform's own rule. */
@Composable
private fun membersOnlyWords(needsAgeCheck: Boolean): String {
    if (!needsAgeCheck) return stringResource(Res.string.adultGate__adultGate__membersOnly)
    val lawAsks = stringResource(Res.string.matureGate__matureGate__lawAsks)
    return "$lawAsks ${stringResource(Res.string.matureGate__matureGate__logInFirst)}"
}
