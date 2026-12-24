/*
 * The member's support requests, and one request with its messages (S1-E16-22; boards J15 and J21;
 * story S1-E11-13 on the website).
 * Who calls it: SettingsPartScreen and RouteScreen.
 * What it calls next: SupportRepository, through SupportRequestsViewModel and SupportRequestModel.
 */
package tech.ghemotoc.ui.help

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import kotlinx.datetime.number
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.SupportTicketStatus
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SupportRequestLine
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.support__list__empty
import tech.ghemotoc.ui.resources.support__list__requestNumber
import tech.ghemotoc.ui.resources.support__list__states__answered
import tech.ghemotoc.ui.resources.support__list__states__closed
import tech.ghemotoc.ui.resources.support__list__states__new
import tech.ghemotoc.ui.resources.support__list__states__on_hold
import tech.ghemotoc.ui.resources.support__list__states__open
import tech.ghemotoc.ui.resources.support__list__states__pending_on_user
import tech.ghemotoc.ui.resources.support__list__states__solved
import tech.ghemotoc.ui.resources.support__list__title
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Keeps the list while the phone turns. */
class SupportRequestsViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its loading. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { backend.support.requests() }
}

/** The list. @param modifier size and padding from the frame. */
@Composable
internal fun SupportRequestsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "support-requests") { SupportRequestsViewModel(backend) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(loader)
    val title = stringResource(Res.string.support__list__title)
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { requests ->
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
                if (requests.isEmpty()) {
                    StartMessage(stringResource(Res.string.support__list__empty), modifier = Modifier.padding(top = GhemotocSpace.section))
                } else {
                    SettingsGroup { requests.forEach { request -> row { RequestRow(request) } } }
                }
                AskForHelpButton()
            }
        }
    }
}

/** Subject, number, the day of the last message, and how it stands. */
@Composable
private fun RequestRow(request: SupportRequestLine) {
    val navigator = LocalAppNavigator.current
    val number = stringResource(Res.string.support__list__requestNumber, request.number.toString())
    val day = request.lastMessageAt?.let { Instant.parseOrNull(it) }?.let { longDate(it) }
    SettingRow(
        request.subject,
        onOpen = { navigator.open(AppRoute.SupportRequest(request.number)) },
        value = stringResource(if (request.isAnswered) Res.string.support__list__states__answered else nameOf(request.status)),
        line = listOfNotNull(number, day).joinToString(" · "),
    )
}

/** How a request stands, in one or two words. */
private fun nameOf(status: SupportTicketStatus): StringResource = when (status) {
    SupportTicketStatus.NEW -> Res.string.support__list__states__new
    SupportTicketStatus.OPEN -> Res.string.support__list__states__open
    SupportTicketStatus.PENDING_ON_USER -> Res.string.support__list__states__pending_on_user
    SupportTicketStatus.ON_HOLD -> Res.string.support__list__states__on_hold
    SupportTicketStatus.SOLVED -> Res.string.support__list__states__solved
    SupportTicketStatus.CLOSED -> Res.string.support__list__states__closed
}
