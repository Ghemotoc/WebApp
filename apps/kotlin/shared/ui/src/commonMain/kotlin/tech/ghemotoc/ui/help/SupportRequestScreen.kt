/*
 * One support request: its messages, and a field to answer (S1-E16-22; board J21).
 * Who calls it: RouteScreen, from the list, from Ask for help and from a notification.
 * What it calls next: SupportRequestModel, then SupportRepository.
 */
package tech.ghemotoc.ui.help

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.datetime.number
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.SupportTicketStatus
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SUPPORT_MESSAGE_MAX_LENGTH
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SupportMessage
import tech.ghemotoc.data.SupportThread
import tech.ghemotoc.ui.components.BottomBar
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.support__list__requestNumber
import tech.ghemotoc.ui.resources.support__ticket__closed
import tech.ghemotoc.ui.resources.support__ticket__mergedInto
import tech.ghemotoc.ui.resources.support__ticket__reopenNote
import tech.ghemotoc.ui.resources.support__ticket__replyLabel
import tech.ghemotoc.ui.resources.support__ticket__send
import tech.ghemotoc.ui.resources.support__ticket__team
import tech.ghemotoc.ui.resources.support__ticket__you
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.momentText

/** The answer being written. */
data class AnswerState(val text: String = "", val isSending: Boolean = false, val problem: RequestProblem? = null)

/** Keeps one request and the answer being written while the phone turns. */
class SupportRequestModel(private val backend: GhemotocBackend, private val number: Int) : ViewModel() {
    /** The messages. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { backend.support.request(number) }

    private val current = MutableStateFlow(AnswerState())

    /** What the answer field draws. */
    val answer: StateFlow<AnswerState> = current.asStateFlow()

    /** The member typed. */
    fun write(text: String) = current.update {
        if (it.isSending) it else it.copy(text = text.take(SUPPORT_MESSAGE_MAX_LENGTH), problem = null)
    }

    /** Sends the answer once, then reads the messages again: a solved request is open now. */
    fun send() {
        val state = current.value
        if (state.isSending) return
        if (state.text.isBlank()) {
            current.value = state.copy(problem = RequestProblem.NoMessage)
            return
        }
        current.value = state.copy(isSending = true, problem = null)
        viewModelScope.launch {
            when (val answer = backend.support.answer(number, state.text)) {
                is DataResult.Failure -> current.value = state.copy(problem = requestProblemFor(answer))
                is DataResult.Success -> {
                    current.value = AnswerState()
                    loader.reloadAfterChange()
                }
            }
        }
    }
}

/** The page. @param number the request's number. */
@Composable
internal fun SupportRequestScreen(number: Int, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "support-request-$number") { SupportRequestModel(backend, number) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val answer by model.answer.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val title = stringResource(Res.string.support__list__requestNumber, number.toString())
    val takesAnswers = (state as? ScreenState.Ready)?.value?.takesAnswers == true
    ListPage(
        modifier.imePadding(),
        bar = { ScreenTopBar(title) },
        foot = if (takesAnswers) ({ AnswerField(answer, model::write, model::send) }) else null,
    ) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
            PageSection {
                LibraryPage(state, title, model.loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { Messages(it) }
            }
            PageFoot()
        }
    }
}

/** The subject, then who wrote what, the oldest first. */
@Composable
private fun Messages(request: SupportThread) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
        SectionTitle(request.subject)
        request.messages.forEach { MessageBlock(it) }
        val note = when {
            request.mergedInto != null -> stringResource(Res.string.support__ticket__mergedInto, request.mergedInto.toString())
            request.status == SupportTicketStatus.CLOSED -> stringResource(Res.string.support__ticket__closed, request.number.toString())
            request.status == SupportTicketStatus.SOLVED -> stringResource(Res.string.support__ticket__reopenNote)
            else -> null
        }
        if (note != null) HintLine(note)
    }
}

/** One message: who and when, then the words. A screen reader reads them together. */
@Composable
private fun MessageBlock(message: SupportMessage) {
    Column(Modifier.semantics(mergeDescendants = true) { }, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        val who = if (message.isFromTeam) Res.string.support__ticket__team else Res.string.support__ticket__you
        Text(stringResource(who), style = GhemotocText.label, color = GhemotocTokens.colors.heading)
        Instant.parseOrNull(message.at)?.let { HintLine(momentText(it)) }
        Text(message.body, style = GhemotocText.body, color = GhemotocTokens.colors.body)
    }
}

/** The field at the foot, with Send in it. */
@Composable
private fun AnswerField(answer: AnswerState, onWrite: (String) -> Unit, onSend: () -> Unit) {
    val label = stringResource(Res.string.support__ticket__replyLabel)
    BottomBar {
        Column(
            Modifier.widthIn(max = GhemotocSize.columnMax),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField),
        ) {
            val problem = answer.problem?.let { wordsFor(it) }
            FieldBox(
                answer.text,
                onWrite,
                label,
                problem = problem,
                placeholder = label,
                trailing = { IconButton(GhemotocIcons.Send, stringResource(Res.string.support__ticket__send), onSend) },
                isLocked = answer.isSending,
            )
            if (problem != null) ProblemLine(problem)
        }
    }
}
