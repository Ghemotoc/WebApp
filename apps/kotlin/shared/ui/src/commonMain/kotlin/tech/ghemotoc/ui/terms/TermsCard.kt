/*
 * New terms, where the member meets them before posting: a box at the top of Home and the message
 * at the top of Write (S1-E16-37; on the website LegalUpdateNotice.tsx). Reading goes on without a yes.
 * Who calls it: HomeNoticeCard and WritingOffMessage.
 * What it calls next: TermsFlow for the yes, the document's own page for "Read what changed".
 */
package tech.ghemotoc.ui.terms

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.LegalUpdate
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.legal__update__accept
import tech.ghemotoc.ui.resources.legal__update__accepting
import tech.ghemotoc.ui.resources.legal__update__body
import tech.ghemotoc.ui.resources.legal__update__failed
import tech.ghemotoc.ui.resources.legal__update__read
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The box on Home. @param onAccepted the yes is saved, so the box can go. */
@Composable
internal fun TermsCard(updates: List<LegalUpdate>, onAccepted: () -> Unit) {
    val colors = GhemotocTokens.colors
    ContentCard(color = colors.cardYellow, gap = GhemotocSpace.small) {
        Text(
            termsTitle(updates),
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titleCard.centered(),
            color = colors.onCard,
        )
        (termsChanges(updates) + stringResource(Res.string.legal__update__body)).forEach { line ->
            Text(line, Modifier.fillMaxWidth(), style = GhemotocText.body.centered(), color = colors.onCard)
        }
        TermsButtons(updates, onAccepted)
    }
}

/** The same at the top of Write, where the yes opens writing again. */
@Composable
internal fun TermsMessage(updates: List<LegalUpdate>, modifier: Modifier, onAccepted: () -> Unit) {
    val lines = termsChanges(updates) + stringResource(Res.string.legal__update__body)
    StartMessage(termsTitle(updates), lines.joinToString(" "), modifier) { TermsButtons(updates, onAccepted) }
}

/** "Accept and continue" and "Read what changed". */
@Composable
private fun TermsButtons(updates: List<LegalUpdate>, onAccepted: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val flow = viewModel(key = "terms-$language") { TermsViewModel(backend, language) }.flow
    val state by flow.state.collectAsStateWithLifecycle()
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        if (state.hasFailed) ProblemLine(stringResource(Res.string.legal__update__failed))
        ButtonGroup { AcceptButton(state) { flow.accept(updates, onAccepted) } }
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { ReadChangesLink(updates) }
    }
}

/** The one main button, which says that it saves while it does. */
@Composable
internal fun AcceptButton(state: TermsState, onAccept: () -> Unit) {
    val words = if (state.isSaving) Res.string.legal__update__accepting else Res.string.legal__update__accept
    MainButton(stringResource(words), onAccept, isResting = state.isSaving)
}

/** Opens the first document that changed, as on the website. */
@Composable
internal fun ReadChangesLink(updates: List<LegalUpdate>) {
    val navigator = LocalAppNavigator.current
    val first = updates.firstOrNull() ?: return
    LinkButton(stringResource(Res.string.legal__update__read), { navigator.open(AppRoute.LegalDocument(first.slug)) })
}
