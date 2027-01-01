/*
 * Ask for help: a window with what it is about, a subject and a message (S1-E16-22; board J20).
 * Who calls it: Help and support, Help center, Support requests and Contact us.
 * What it calls next: AskForHelpModel, then the page of the request that was sent.
 */
package tech.ghemotoc.ui.help

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.SupportTicketCategory
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHelp__about
import tech.ghemotoc.ui.resources.support__categories__account
import tech.ghemotoc.ui.resources.support__categories__bug
import tech.ghemotoc.ui.resources.support__categories__other
import tech.ghemotoc.ui.resources.support__categories__reading
import tech.ghemotoc.ui.resources.support__categories__safety_question
import tech.ghemotoc.ui.resources.support__categories__school_or_university
import tech.ghemotoc.ui.resources.support__categories__writing
import tech.ghemotoc.ui.resources.support__failures__refused
import tech.ghemotoc.ui.resources.support__failures__too_many
import tech.ghemotoc.ui.resources.support__failures__unreachable
import tech.ghemotoc.ui.resources.support__list__write
import tech.ghemotoc.ui.resources.support__new__body
import tech.ghemotoc.ui.resources.support__new__intro
import tech.ghemotoc.ui.resources.support__new__missingBody
import tech.ghemotoc.ui.resources.support__new__missingSubject
import tech.ghemotoc.ui.resources.support__new__safety
import tech.ghemotoc.ui.resources.support__new__safetyHeading
import tech.ghemotoc.ui.resources.support__new__send
import tech.ghemotoc.ui.resources.support__new__sending
import tech.ghemotoc.ui.resources.support__new__subject
import tech.ghemotoc.ui.resources.support__new__title
import tech.ghemotoc.ui.resources.support__reply__missing

/** The quiet button at the foot of a page of Help, with the window it opens. A visitor gets none. */
@Composable
internal fun AskForHelpButton() {
    if (isVisitor()) return
    var isOpen by rememberSaveable { mutableStateOf(false) }
    ButtonGroup { QuietButton(stringResource(Res.string.support__list__write), onClick = { isOpen = true }) }
    if (isOpen) AskForHelpWindow(onClose = { isOpen = false })
}

/** The window. A sent request opens as its own page, where the answer will stand. */
@Composable
internal fun AskForHelpWindow(onClose: () -> Unit) {
    val support = LocalGhemotocBackend.current.support
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "ask-for-help") { AskForHelpModel(support) }
    val state by model.state.collectAsStateWithLifecycle()
    LaunchedEffect(state.sentNumber) {
        val number = state.sentNumber ?: return@LaunchedEffect
        model.sentShown()
        onClose()
        navigator.open(AppRoute.SupportRequest(number))
    }
    WindowPage(
        stringResource(Res.string.support__new__title),
        onClose,
        buttons = {
            val words = if (state.isSending) Res.string.support__new__sending else Res.string.support__new__send
            MainButton(stringResource(words), model::send, isResting = state.isSending)
        },
        problem = state.problem?.takeIf { it != RequestProblem.NoSubject && it != RequestProblem.NoMessage }?.let { wordsFor(it) },
    ) {
        PickRow(
            stringResource(Res.string.appHelp__about),
            SupportTicketCategory.entries.map { PickChoice(it, stringResource(nameOf(it))) },
            state.category,
            model::pick,
        )
        RequestFields(state, model)
        HintLine(stringResource(Res.string.support__new__safetyHeading) + " " + stringResource(Res.string.support__new__safety))
    }
}

/** Subject and message, each with what is missing under it. */
@Composable
private fun RequestFields(state: AskForHelpState, model: AskForHelpModel) {
    val problem = state.problem
    TextField(
        stringResource(Res.string.support__new__subject),
        state.subject,
        model::writeSubject,
        problem = if (problem == RequestProblem.NoSubject) stringResource(Res.string.support__new__missingSubject) else null,
        isLocked = state.isSending,
    )
    TextField(
        stringResource(Res.string.support__new__body),
        state.message,
        model::writeMessage,
        problem = if (problem == RequestProblem.NoMessage) stringResource(Res.string.support__new__missingBody) else null,
        hint = stringResource(Res.string.support__new__intro),
        minLines = 4,
        isLocked = state.isSending,
    )
}

/** What went wrong, and what to do about it. */
@Composable
internal fun wordsFor(problem: RequestProblem): String = when (problem) {
    RequestProblem.NoSubject -> stringResource(Res.string.support__new__missingSubject)
    RequestProblem.NoMessage -> stringResource(Res.string.support__reply__missing)
    is RequestProblem.TooMany -> stringResource(Res.string.support__failures__too_many, (problem.minutes ?: MINUTES_IN_AN_HOUR).toString())
    RequestProblem.Refused -> stringResource(Res.string.support__failures__refused)
    RequestProblem.Unreachable -> stringResource(Res.string.support__failures__unreachable)
}

/** The limit counts requests in an hour, so an hour is always long enough. */
private const val MINUTES_IN_AN_HOUR = 60

/** What a request is about. */
private fun nameOf(category: SupportTicketCategory): StringResource = when (category) {
    SupportTicketCategory.ACCOUNT -> Res.string.support__categories__account
    SupportTicketCategory.WRITING -> Res.string.support__categories__writing
    SupportTicketCategory.READING -> Res.string.support__categories__reading
    SupportTicketCategory.SAFETY_QUESTION -> Res.string.support__categories__safety_question
    SupportTicketCategory.SCHOOL_OR_UNIVERSITY -> Res.string.support__categories__school_or_university
    SupportTicketCategory.BUG -> Res.string.support__categories__bug
    SupportTicketCategory.OTHER -> Res.string.support__categories__other
}
