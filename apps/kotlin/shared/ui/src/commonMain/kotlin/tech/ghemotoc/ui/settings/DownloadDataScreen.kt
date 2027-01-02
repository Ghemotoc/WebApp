/*
 * Settings › Download data: the whole account in one ZIP, made on the phone, and the copies there
 * already are (S1-E16-41; board J13; story S1-E13-02, GDPR art. 15 and 20).
 * Who calls it: SettingsPartScreen, Delete account and the page of an account that is closing.
 * What it calls next: DataCopyModel with DataCopyMaker; a ready copy opens in the browser, which
 * downloads it.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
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
import tech.ghemotoc.data.DataCopy
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ButtonPlace
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.FullWindowPage
import tech.ghemotoc.ui.components.LocalButtonPlace
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.ownfiles.DataCopyMaker
import tech.ghemotoc.ui.ownfiles.rememberFileWords
import tech.ghemotoc.ui.platform.KeepScreenOn
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__data__ask
import tech.ghemotoc.ui.resources.appDownload__data__earlier
import tech.ghemotoc.ui.resources.appDownload__data__expired
import tech.ghemotoc.ui.resources.appDownload__data__hint
import tech.ghemotoc.ui.resources.appDownload__data__line
import tech.ghemotoc.ui.resources.appDownload__data__making
import tech.ghemotoc.ui.resources.appDownload__data__ready
import tech.ghemotoc.ui.resources.appDownload__data__tooMany
import tech.ghemotoc.ui.resources.appDownload__data__until
import tech.ghemotoc.ui.resources.appDownload__noConnection
import tech.ghemotoc.ui.resources.dataExport__settings__downloadFailed
import tech.ghemotoc.ui.resources.dataExport__settings__downloadName
import tech.ghemotoc.ui.resources.dataExport__settings__failed
import tech.ghemotoc.ui.resources.dataExport__settings__heading
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The letters of a date at the start of a moment: "2026-12-28". */
private const val DATE_LENGTH = 10

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun DownloadDataScreen(modifier: Modifier) {
    SettingsFrame(stringResource(Res.string.dataExport__settings__heading), modifier) {
        // The same parts as in the window, so they start at the left here too (S1-E16-81).
        CompositionLocalProvider(LocalButtonPlace provides ButtonPlace.InColumn) { DownloadData() }
    }
}

/** The same as a window, from a page where leaving would lose the place: closing an account. */
@Composable
internal fun DownloadDataWindow(onClose: () -> Unit) =
    FullWindowPage(stringResource(Res.string.dataExport__settings__heading), onClose) { DownloadData() }

/** What the copy holds, the button that makes one, and the copies there are. */
@Composable
private fun DownloadData() {
    val backend = LocalGhemotocBackend.current
    val words = rememberFileWords()
    val model = viewModel(key = "data-copies") { DataCopyViewModel(backend) }.model
    val maker = remember(backend, words) { DataCopyMaker(backend.ownData, backend.dataCopies, words) }
    val page by model.loader.state.collectAsStateWithLifecycle()
    val step by model.step.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.dataExport__settings__heading)
    LibraryPage(page, title, model.loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) { copies ->
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
            LineText(stringResource(Res.string.appDownload__data__line))
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                (step as? CopyStep.Failed)?.let { ProblemLine(stringResource(it.words)) }
                ButtonGroup {
                    MainButton(
                        stringResource(Res.string.appDownload__data__ask),
                        onClick = { model.ask(maker::make) },
                        isResting = step == CopyStep.Making,
                    )
                }
                StepLine(step)
            }
            if (copies.isNotEmpty()) EarlierCopies(copies, model)
        }
    }
}

/** What happens now; a screen reader reads it out when it changes. */
@Composable
private fun StepLine(step: CopyStep) {
    if (step == CopyStep.Making) KeepScreenOn()
    val words = when (step) {
        CopyStep.Making -> Res.string.appDownload__data__making
        CopyStep.Done -> Res.string.appDownload__data__ready
        else -> Res.string.appDownload__data__hint
    }
    CenteredHint(stringResource(words), Modifier.semantics { liveRegion = LiveRegionMode.Polite })
}

/** The copies, the newest first. One whose seven days are over says so and opens nothing. */
@Composable
private fun EarlierCopies(copies: List<DataCopy>, model: DataCopyModel) {
    val browser = LocalUriHandler.current
    SettingsGroup(stringResource(Res.string.appDownload__data__earlier)) {
        copies.forEach { copy ->
            row {
                val savedName = stringResource(Res.string.dataExport__settings__downloadName, copy.createdAt.take(DATE_LENGTH))
                val isThere = remember(copy) { copy.isStillThere() }
                SettingRow(
                    dateOf(copy.createdAt),
                    onOpen = if (isThere) ({ model.open(copy, savedName, browser::openUri) }) else null,
                    line = if (isThere) {
                        stringResource(Res.string.appDownload__data__until, dateOf(copy.expiresAt.orEmpty()))
                    } else {
                        stringResource(Res.string.appDownload__data__expired)
                    },
                )
            }
        }
    }
}

/** "28 December 2026", or "" when the database's moment can't be read. */
@Composable
private fun dateOf(moment: String): String = Instant.parseOrNull(moment)?.let { longDate(it) }.orEmpty()

/** A line of the window. */
@Composable
private fun LineText(text: String) = Text(
    text,
    Modifier.fillMaxWidth().padding(top = GhemotocSpace.small),
    style = GhemotocText.body,
    color = GhemotocTokens.colors.body,
)

/** Why there is no copy, or why one didn't open. */
private val CopyStep.Failed.words: StringResource
    get() = when {
        problem == DataProblem.Offline -> Res.string.appDownload__noConnection
        isOpening -> Res.string.dataExport__settings__downloadFailed
        problem == DataProblem.TooMany -> Res.string.appDownload__data__tooMany
        else -> Res.string.dataExport__settings__failed
    }
