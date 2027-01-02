/*
 * Settings › Data requests: what the member asked us to send, move, correct or delete, until when
 * we answer, the files of a copy, and "Was it you?" for a request that came by email or post
 * (S1-E16-100; the website's MyDataRequestsSection, story S1-E11-09).
 * Who calls it: SettingsPartScreen; its row in Settings is there only for a member with a request,
 * and the notifications about a request open it too.
 * What it calls next: DataRequestModel; a file opens in the browser, which downloads it.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataRequest
import tech.ghemotoc.data.dayNamed
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ButtonPlace
import tech.ghemotoc.ui.components.LocalButtonPlace
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.fileSizeText
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.dataExport__settings__downloadFailed
import tech.ghemotoc.ui.resources.dataRequests__mine__answerFailed
import tech.ghemotoc.ui.resources.dataRequests__mine__answered
import tech.ghemotoc.ui.resources.dataRequests__mine__channels__email
import tech.ghemotoc.ui.resources.dataRequests__mine__channels__in_app
import tech.ghemotoc.ui.resources.dataRequests__mine__channels__post
import tech.ghemotoc.ui.resources.dataRequests__mine__confirmed
import tech.ghemotoc.ui.resources.dataRequests__mine__copyReady
import tech.ghemotoc.ui.resources.dataRequests__mine__deadline
import tech.ghemotoc.ui.resources.dataRequests__mine__denied
import tech.ghemotoc.ui.resources.dataRequests__mine__download
import tech.ghemotoc.ui.resources.dataRequests__mine__extended
import tech.ghemotoc.ui.resources.dataRequests__mine__fileLine
import tech.ghemotoc.ui.resources.dataRequests__mine__heading
import tech.ghemotoc.ui.resources.dataRequests__mine__intro
import tech.ghemotoc.ui.resources.dataRequests__mine__no
import tech.ghemotoc.ui.resources.dataRequests__mine__noLabel
import tech.ghemotoc.ui.resources.dataRequests__mine__notWaiting
import tech.ghemotoc.ui.resources.dataRequests__mine__question
import tech.ghemotoc.ui.resources.dataRequests__mine__received
import tech.ghemotoc.ui.resources.dataRequests__mine__title
import tech.ghemotoc.ui.resources.dataRequests__mine__types__copy
import tech.ghemotoc.ui.resources.dataRequests__mine__types__correct
import tech.ghemotoc.ui.resources.dataRequests__mine__types__delete
import tech.ghemotoc.ui.resources.dataRequests__mine__types__move
import tech.ghemotoc.ui.resources.dataRequests__mine__types__other
import tech.ghemotoc.ui.resources.dataRequests__mine__yes
import tech.ghemotoc.ui.resources.dataRequests__mine__yesLabel
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.momentText

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun DataRequestsScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "data-requests") { DataRequestViewModel(backend) }.model
    val state by model.loader.state.collectAsStateWithLifecycle()
    val step by model.step.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val title = stringResource(Res.string.dataRequests__mine__heading)
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, model.loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { requests ->
            CompositionLocalProvider(LocalButtonPlace provides ButtonPlace.InColumn) {
                Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
                    PageText(stringResource(Res.string.dataRequests__mine__intro))
                    requests.forEach { request ->
                        // The last press belongs to one request; the others rest while it is on its way.
                        val own = if (request.reference == step.reference) step else DataRequestStep(isSending = step.isSending)
                        RequestPart(request, own, model)
                    }
                }
            }
        }
    }
}

/** One request: its number and kind, its days, the question or what was answered, and its files. */
@Composable
private fun RequestPart(request: DataRequest, step: DataRequestStep, model: DataRequestModel) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        SectionTitle(stringResource(Res.string.dataRequests__mine__title, request.reference, stringResource(nameOfType(request.type))))
        PageText(stringResource(Res.string.dataRequests__mine__received, dayText(request.receivedOn)))
        PageText(
            if (request.isOpen) {
                stringResource(Res.string.dataRequests__mine__deadline, dayText(request.deadline))
            } else {
                stringResource(Res.string.dataRequests__mine__answered)
            },
        )
        request.extensionReason?.takeIf { request.isOpen }?.let { PageText(stringResource(Res.string.dataRequests__mine__extended, it)) }
        WhoSentIt(request, step, model)
        if (request.files.isNotEmpty()) CopyFiles(request, model)
        step.problem?.let { ProblemLine(stringResource(it.words)) }
    }
}

/** "Was it you?" with its two answers, or the answer the member gave, read out when it changes. */
@Composable
private fun WhoSentIt(request: DataRequest, step: DataRequestStep, model: DataRequestModel) {
    when {
        request.isConfirmed -> AnswerGiven(Res.string.dataRequests__mine__confirmed)
        request.isDenied -> AnswerGiven(Res.string.dataRequests__mine__denied)
        request.asksWhoSentIt -> {
            PageText(stringResource(Res.string.dataRequests__mine__question, stringResource(nameOfChannel(request.channel))))
            ButtonGroup {
                MainButton(
                    stringResource(Res.string.dataRequests__mine__yes),
                    onClick = { model.answer(request, isMine = true) },
                    // Two requests may ask at once: a screen reader says which one this is about.
                    spokenText = stringResource(Res.string.dataRequests__mine__yesLabel, request.reference),
                    isResting = step.isSending,
                )
                QuietButton(
                    stringResource(Res.string.dataRequests__mine__no),
                    onClick = { model.answer(request, isMine = false) },
                    spokenText = stringResource(Res.string.dataRequests__mine__noLabel, request.reference),
                    isResting = step.isSending,
                )
            }
        }
    }
}

/** What the member answered. */
@Composable
private fun AnswerGiven(words: StringResource) = Text(
    stringResource(words),
    Modifier.semantics { liveRegion = LiveRegionMode.Polite },
    style = GhemotocText.body,
    color = GhemotocTokens.colors.body,
)

/** Until when the files are there, and a row for each that downloads it. */
@Composable
private fun CopyFiles(request: DataRequest, model: DataRequestModel) {
    val browser = LocalUriHandler.current
    val language = interfaceLanguage()
    val until = Instant.parseOrNull(request.files.first().expiresAt)?.let { momentText(it) }.orEmpty()
    PageText(stringResource(Res.string.dataRequests__mine__copyReady, until))
    SettingsGroup {
        request.files.forEach { file ->
            row {
                SettingRow(
                    stringResource(Res.string.dataRequests__mine__fileLine, file.displayName, fileSizeText(file.bytes ?: 0, language)),
                    onOpen = { model.open(request, file, browser::openUri) },
                    value = stringResource(Res.string.dataRequests__mine__download),
                    hasArrow = false,
                )
            }
        }
    }
}

/** "28 December 2026", or the database's own day when it can't be read. */
@Composable
private fun dayText(day: String): String = dayNamed(day)?.let { longDate(it) } ?: day

/** What the request was for; a kind added later reads as "something else". */
private fun nameOfType(type: String): StringResource = when (type) {
    "copy" -> Res.string.dataRequests__mine__types__copy
    "move" -> Res.string.dataRequests__mine__types__move
    "correct" -> Res.string.dataRequests__mine__types__correct
    "delete" -> Res.string.dataRequests__mine__types__delete
    else -> Res.string.dataRequests__mine__types__other
}

/** How it reached us. Only requests from outside the app are asked about. */
private fun nameOfChannel(channel: String): StringResource = when (channel) {
    "in_app" -> Res.string.dataRequests__mine__channels__in_app
    "post" -> Res.string.dataRequests__mine__channels__post
    else -> Res.string.dataRequests__mine__channels__email
}

/** Why the last press did nothing. */
private val DataRequestProblem.words: StringResource
    get() = when (this) {
        DataRequestProblem.NotSaved -> Res.string.dataRequests__mine__answerFailed
        DataRequestProblem.NoLongerWaits -> Res.string.dataRequests__mine__notWaiting
        DataRequestProblem.NotOpened -> Res.string.dataExport__settings__downloadFailed
    }
