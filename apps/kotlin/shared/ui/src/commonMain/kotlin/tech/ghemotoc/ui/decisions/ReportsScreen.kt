/*
 * Reports and decisions: what moderators decided about the member's posts, and the reports the member
 * sent (S1-E16-37, boards W05 and W05f; on the website /my-reports, story S1-E10-04).
 * Who calls it: SettingsPartScreen, from Privacy, the Inbox and Write.
 * What it calls next: ReportQuestions and StatementRepository; each row opens its own page.
 */
package tech.ghemotoc.ui.decisions

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.Decision
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SentReport
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.statements__decisions__empty
import tech.ghemotoc.ui.resources.statements__decisions__heading
import tech.ghemotoc.ui.resources.statements__page__title
import tech.ghemotoc.ui.resources.statements__reports__decided
import tech.ghemotoc.ui.resources.statements__reports__empty
import tech.ghemotoc.ui.resources.statements__reports__heading
import tech.ghemotoc.ui.resources.statements__reports__sent
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the page while the phone turns. */
class ReportsViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its loading. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { backend.statements.reportsAndDecisions() }
}

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun ReportsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "reports-and-decisions") { ReportsViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(loader)
    val title = stringResource(Res.string.statements__page__title)
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { lists ->
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
                ReportQuestions()
                Decisions(lists.decisions)
                Reports(lists.reports)
            }
        }
    }
}

/** Decisions about the member's posts or account. */
@Composable
private fun Decisions(decisions: List<Decision>) {
    val navigator = LocalAppNavigator.current
    SettingsGroup(stringResource(Res.string.statements__decisions__heading)) {
        if (decisions.isEmpty()) row { NothingYet(Res.string.statements__decisions__empty) }
        decisions.forEach { decision ->
            row {
                val day = dayText(decision.issuedAt)?.let { stringResource(Res.string.statements__reports__decided, it) }
                OpeningRow(titleOf(decision), day) { navigator.open(AppRoute.Decision(decision.reference)) }
            }
        }
    }
}

/** The reports the member sent: what was reported, how it stands and the day. */
@Composable
private fun Reports(reports: List<SentReport>) {
    val navigator = LocalAppNavigator.current
    SettingsGroup(stringResource(Res.string.statements__reports__heading)) {
        if (reports.isEmpty()) row { NothingYet(Res.string.statements__reports__empty) }
        reports.forEach { report ->
            row {
                val day = dayText(report.sentAt)?.let { stringResource(Res.string.statements__reports__sent, it) }
                val line = listOfNotNull(stringResource(stateOf(report).status), day).joinToString(FACT_DOT)
                OpeningRow(nameOf(report), line) { navigator.open(AppRoute.SentReport(report.reference)) }
            }
        }
    }
}

/** A row that opens a page. */
@Composable
private fun OpeningRow(title: String, line: String?, onOpen: () -> Unit) =
    ListRow(title, line, titleLook(), onOpen, after = { if (!hasLargeText()) ForwardArrow() })

/** The line of a group with nothing in it. */
@Composable
private fun NothingYet(words: StringResource) =
    Text(
        stringResource(words),
        Modifier.padding(vertical = GhemotocSpace.small),
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
    )
