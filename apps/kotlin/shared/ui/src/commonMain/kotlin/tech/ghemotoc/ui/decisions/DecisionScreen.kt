/*
 * One decision of the moderators with its reasons, and the way to appeal it (S1-E16-37, boards W05b
 * and W05d; DSA art. 17 and 20; on the website StatementCard and AppealSection).
 * Who calls it: RouteScreen, from Reports and decisions and from a notification.
 * What it calls next: DecisionModel, then AppealWindow.
 */
package tech.ghemotoc.ui.decisions

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.Decision
import tech.ghemotoc.data.DecisionAppeal
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WebsiteWindow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.mail__list__intro
import tech.ghemotoc.ui.resources.mail__list__title
import tech.ghemotoc.ui.resources.statements__appeals__askModerators
import tech.ghemotoc.ui.resources.statements__appeals__ended
import tech.ghemotoc.ui.resources.statements__appeals__open
import tech.ghemotoc.ui.resources.statements__appeals__open_form
import tech.ghemotoc.ui.resources.statements__appeals__outcomes__overturned
import tech.ghemotoc.ui.resources.statements__appeals__outcomes__upheld
import tech.ghemotoc.ui.resources.statements__appeals__until
import tech.ghemotoc.ui.resources.statements__decisions__about
import tech.ghemotoc.ui.resources.statements__decisions__howFound
import tech.ghemotoc.ui.resources.statements__decisions__meta
import tech.ghemotoc.ui.resources.statements__decisions__rule
import tech.ghemotoc.ui.resources.statements__decisions__whatWeDid
import tech.ghemotoc.ui.resources.statements__decisions__why
import tech.ghemotoc.ui.resources.statements__page__title
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The website's page for writing to the moderators; the apps have none. */
internal const val MODERATOR_MAIL_PATH = "/moderator-mail"

/** The page. @param reference the decision's name, such as "S-000123". */
@Composable
internal fun DecisionScreen(reference: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "decision-$reference") { DecisionViewModel(backend, reference) }.model
    val state by model.loader.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.statements__page__title)
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, model.loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { decision ->
            Column {
                Reasons(decision)
                Appeal(decision, model)
            }
        }
    }
}

/** What was decided, when, and why. */
@Composable
private fun Reasons(decision: Decision) {
    val meta = dayText(decision.issuedAt)?.let { stringResource(Res.string.statements__decisions__meta, it, decision.reference) }
    DetailHead(titleOf(decision), meta ?: decision.reference)
    decision.itemSummary?.let { DetailFact(Res.string.statements__decisions__about, it) }
    whatWeDid(decision)?.let { DetailFact(Res.string.statements__decisions__whatWeDid, it) }
    DetailFact(Res.string.statements__decisions__why, reasonsOf(decision))
    DetailFact(Res.string.statements__decisions__rule, ruleOf(decision))
    DetailFact(Res.string.statements__decisions__howFound, howFound(decision))
}

/** How the last appeal went, until when one can be sent, and the way to the moderators. */
@Composable
private fun Appeal(decision: Decision, model: DecisionModel) {
    val appeal by model.appeal.collectTyped()
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.large),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        decision.appeal?.let { AppealSoFar(it) }
        val lastDay = dayText(decision.appealUntil)
        if (decision.canAppeal) {
            if (lastDay != null) DetailLine(stringResource(Res.string.statements__appeals__until, lastDay))
            ButtonGroup {
                val words = stringResource(Res.string.statements__appeals__open_form)
                // Once it was looked at again, asking a second time is no longer the main thing here.
                if (decision.appeal == null) MainButton(words, model::openAppeal) else QuietButton(words, model::openAppeal)
            }
        } else if (!decision.isWithinAppealTime && lastDay != null) {
            DetailLine(stringResource(Res.string.statements__appeals__ended, lastDay))
        }
        AskModerators(decision.reference)
    }
    if (appeal.isOpen) AppealWindow(appeal, model)
}

/** The appeal that waits, or its outcome with the moderator's words (DSA art. 20(5)); read aloud once it was sent. */
@Composable
private fun AppealSoFar(appeal: DecisionAppeal) {
    val words = when (appeal.status) {
        "upheld" -> stringResource(Res.string.statements__appeals__outcomes__upheld, appeal.reference)
        "overturned" -> stringResource(Res.string.statements__appeals__outcomes__overturned, appeal.reference)
        else -> stringResource(Res.string.statements__appeals__open, appeal.reference, dayText(appeal.createdAt).orEmpty())
    }
    Column(
        Modifier.semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        PageText(words)
        appeal.message?.let { PageText(it) }
    }
}

/** The way to the moderators, who answer on the website. */
@Composable
private fun AskModerators(decisionReference: String) {
    var isOpen by rememberSaveable { mutableStateOf(false) }
    Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
        LinkButton(stringResource(Res.string.statements__appeals__askModerators), onClick = { isOpen = true })
    }
    if (isOpen) {
        WebsiteWindow(
            stringResource(Res.string.mail__list__title),
            stringResource(Res.string.mail__list__intro),
            "$MODERATOR_MAIL_PATH/new?decision=$decisionReference",
            onClose = { isOpen = false },
        )
    }
}
