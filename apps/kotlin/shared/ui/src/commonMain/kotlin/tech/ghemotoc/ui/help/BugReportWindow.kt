/*
 * Report a bug: a window with what went wrong and, only while its switch is on, the phone and the
 * app's version (S1-E16-22; board X33; bundle TRIAL-FEEDBACK on the website).
 * Who calls it: Help and support.
 * What it calls next: BugReportRepository, through BugReportModel.
 */
package tech.ghemotoc.ui.help

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.BugReportRepository
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DeviceDetails
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.platform.rememberDeviceSummary
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHelp__deviceDetails
import tech.ghemotoc.ui.resources.appHelp__steps
import tech.ghemotoc.ui.resources.support__new__sending
import tech.ghemotoc.ui.resources.trial__bugReport__limited
import tech.ghemotoc.ui.resources.trial__bugReport__message
import tech.ghemotoc.ui.resources.trial__bugReport__missing
import tech.ghemotoc.ui.resources.trial__bugReport__send
import tech.ghemotoc.ui.resources.trial__bugReport__title
import tech.ghemotoc.ui.resources.trial__bugReport__unsent
import tech.ghemotoc.ui.story.interfaceLanguage

/** The longest text of each field, so that both together stay under what the website takes. */
private const val LONGEST_FIELD = 1_900

/** What keeps a report from going out. */
enum class BugProblem { Missing, TooMany, Unsent }

/**
 * The window's fields.
 * @property reference what to quote, once the report is in.
 */
data class BugReportState(
    val message: String = "",
    val steps: String = "",
    val sendsDevice: Boolean = true,
    val isSending: Boolean = false,
    val problem: BugProblem? = null,
    val reference: String? = null,
)

/** Keeps the report while the phone turns, and after the window was swiped away by accident. */
class BugReportModel(private val reports: BugReportRepository) : ViewModel() {
    private val current = MutableStateFlow(BugReportState())

    /** What the window draws. */
    val state: StateFlow<BugReportState> = current.asStateFlow()

    /** What went wrong. */
    fun writeMessage(message: String) = change { it.copy(message = message.take(LONGEST_FIELD), problem = null) }

    /** How to see it again. */
    fun writeSteps(steps: String) = change { it.copy(steps = steps.take(LONGEST_FIELD)) }

    /** Whether the phone's details go with it. */
    fun switchDevice(sendsDevice: Boolean) = change { it.copy(sendsDevice = sendsDevice) }

    /**
     * Sends the report once.
     * @param device the phone's details; they leave the phone only while the switch is on.
     * @param stepsTitle stands above the steps in the ticket.
     */
    fun send(device: DeviceDetails, stepsTitle: String, language: String) {
        val state = current.value
        if (state.isSending) return
        if (state.message.isBlank()) {
            current.value = state.copy(problem = BugProblem.Missing)
            return
        }
        val text = if (state.steps.isBlank()) state.message else "${state.message.trim()}\n\n$stepsTitle\n${state.steps.trim()}"
        current.value = state.copy(isSending = true, problem = null)
        viewModelScope.launch {
            current.value = when (val answer = reports.send(text, device.takeIf { state.sendsDevice }, language)) {
                is DataResult.Success -> BugReportState(reference = answer.value)
                is DataResult.Failure ->
                    state.copy(problem = if (answer.problem == DataProblem.TooMany) BugProblem.TooMany else BugProblem.Unsent)
            }
        }
    }

    /** The page under the window shows the reference now, so the next report starts empty. */
    fun sentShown() = current.update { it.copy(reference = null) }

    /** What is on its way can't change. */
    private fun change(edit: (BugReportState) -> BugReportState) = current.update { if (it.isSending) it else edit(it) }
}

/** The window. @param onSent gets the reference to quote. */
@Composable
internal fun BugReportWindow(onClose: () -> Unit, onSent: (String) -> Unit) {
    val reports = LocalGhemotocBackend.current.bugReports
    val model = viewModel(key = "bug-report") { BugReportModel(reports) }
    val state by model.state.collectAsStateWithLifecycle()
    LaunchedEffect(state.reference) {
        val reference = state.reference ?: return@LaunchedEffect
        model.sentShown()
        onClose()
        onSent(reference)
    }
    val device = DeviceDetails(rememberDeviceSummary(), screenSizeWords())
    val stepsTitle = stringResource(Res.string.appHelp__steps)
    val language = interfaceLanguage()
    WindowPage(
        stringResource(Res.string.trial__bugReport__title),
        onClose,
        buttons = {
            val words = if (state.isSending) Res.string.support__new__sending else Res.string.trial__bugReport__send
            MainButton(stringResource(words), { model.send(device, stepsTitle, language) }, isResting = state.isSending)
        },
        problem = when (state.problem) {
            BugProblem.TooMany -> stringResource(Res.string.trial__bugReport__limited)
            BugProblem.Unsent -> stringResource(Res.string.trial__bugReport__unsent)
            BugProblem.Missing, null -> null
        },
    ) { BugFields(state, model, device.device) }
}

/** The two texts and the switch. */
@Composable
private fun BugFields(state: BugReportState, model: BugReportModel, deviceLine: String) {
    TextField(
        stringResource(Res.string.trial__bugReport__message),
        state.message,
        model::writeMessage,
        problem = if (state.problem == BugProblem.Missing) stringResource(Res.string.trial__bugReport__missing) else null,
        minLines = 3,
        isLocked = state.isSending,
    )
    TextField(stringResource(Res.string.appHelp__steps), state.steps, model::writeSteps, minLines = 2, isLocked = state.isSending)
    LastRow { SwitchRow(stringResource(Res.string.appHelp__deviceDetails), deviceLine, state.sendsDevice, model::switchDevice) }
}

/** "412 x 915": the window in dp. */
@Composable
private fun screenSizeWords(): String {
    val size = LocalWindowInfo.current.containerDpSize
    return "${size.width.value.toInt()} x ${size.height.value.toInt()}"
}
