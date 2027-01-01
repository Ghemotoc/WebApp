/*
 * One report the member sent, and what came of it (S1-E16-37, board W05e; DSA art. 16(5)).
 * Who calls it: RouteScreen, from Reports and decisions.
 * What it calls next: StatementRepository.report() and, for an appeal, Contact us. It never says what happened to another person.
 */
package tech.ghemotoc.ui.decisions

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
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
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SentReport
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.statements__page__title
import tech.ghemotoc.ui.resources.statements__reports__appeal
import tech.ghemotoc.ui.resources.statements__reports__decided
import tech.ghemotoc.ui.resources.statements__reports__sent
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.story.splitMarked
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the page while the phone turns. */
class SentReportViewModel(backend: GhemotocBackend, reference: String) : ViewModel() {
    /** Its loading. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { backend.statements.report(reference) }
}

/** The page. @param reference the report's name, such as "R-000031". */
@Composable
internal fun SentReportScreen(reference: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "report-$reference") { SentReportViewModel(backend, reference) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.statements__page__title)
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { report ->
            Column {
                DetailHead(nameOf(report), lineOf(report))
                val outcome = stateOf(report)
                DetailFact(outcome.status, stringResource(outcome.meaning))
                if (report.isDecided == true) AppealLine(report.reference)
            }
        }
    }
}

/** How to appeal a decided report; "Write to the moderators" opens Contact us (S1-E10-42). */
@Composable
private fun AppealLine(reference: String) {
    val navigator = LocalAppNavigator.current
    val line = splitMarked(stringResource(Res.string.statements__reports__appeal, reference), "contact")
    val linkLook = TextLinkStyles(SpanStyle(GhemotocTokens.colors.link, textDecoration = TextDecoration.Underline))
    val contact = LinkAnnotation.Clickable("contact", linkLook) { navigator.open(AppRoute.SettingsPart(SettingsPage.ContactUs)) }
    Text(
        buildAnnotatedString {
            append(line.before)
            withLink(contact) { append(line.inside) }
            append(line.after)
        },
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium),
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
    )
}

/**
 * The reason the member picked and the two days. The reason stands here and not beside the outcome,
 * so that nobody reads it as the reason for the decision (Sasha, 28 Dec 2026).
 */
@Composable
private fun lineOf(report: SentReport): String = listOfNotNull(
    reasonOf(report),
    dayText(report.sentAt)?.let { stringResource(Res.string.statements__reports__sent, it) },
    dayText(report.decidedAt)?.let { stringResource(Res.string.statements__reports__decided, it) },
).joinToString(FACT_DOT)
