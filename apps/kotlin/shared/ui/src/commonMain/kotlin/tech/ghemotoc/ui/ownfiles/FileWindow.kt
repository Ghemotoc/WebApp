/*
 * The window that makes a file of the member's own work: the choices, the work, then Open and Save
 * (S1-E16-41; board D19, with the steps of a classic's download, boards B29d to B29i).
 *
 * The file is made on the phone, and nothing is saved before the member chooses.
 * Who calls it: StoryDownloadWindow and AtlasDownloadWindow.
 * What it calls next: the maker it is given, and FileParts.kt for the finished file.
 */
package tech.ghemotoc.ui.ownfiles

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.bookfile.FileButtons
import tech.ghemotoc.ui.bookfile.FileIsReady
import tech.ghemotoc.ui.bookfile.FileOutcome
import tech.ghemotoc.ui.bookfile.fileWordsAlign
import tech.ghemotoc.ui.bookfile.forget
import tech.ghemotoc.ui.bookfile.notSavedWords
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.platform.KeepScreenOn
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__checkConnection
import tech.ghemotoc.ui.resources.appDownload__noConnection
import tech.ghemotoc.ui.resources.classicDownload__noPdf__letters
import tech.ghemotoc.ui.resources.classicDownload__notMade
import tech.ghemotoc.ui.resources.classicDownload__nothingSavedTryAgain
import tech.ghemotoc.ui.resources.classicDownload__saved
import tech.ghemotoc.ui.resources.classicDownload__stop
import tech.ghemotoc.ui.resources.classicDownload__tryAgain
import tech.ghemotoc.ui.resources.classicDownload__unavailable
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the window asks for and how it makes the file.
 *
 * @property submit the words of the main button.
 * @property working what the window says while it works.
 * @property problem what is missing from the choices, or null.
 * @property mayStart looks at the choices when the button is pressed; false keeps the window there.
 * @property make makes the file from the choices as they are now.
 * @property otherFormat the way on when this phone can't make the PDF, or null when there is none.
 */
internal class FileTask(
    val title: String,
    val submit: String,
    val working: String,
    val problem: String? = null,
    val mayStart: () -> Boolean = { true },
    val otherFormat: OtherFormat? = null,
    val make: suspend () -> FileResult,
)

/** @property onPick changes the choice; the window makes the file straight after. */
internal class OtherFormat(val words: String, val onPick: () -> Unit)

/** The window. @param choices what the member picks before the file is made. */
@Composable
internal fun FileWindow(task: FileTask, onClose: () -> Unit, choices: @Composable () -> Unit) {
    var phase by rememberSaveable(stateSaver = FilePhaseSaver) { mutableStateOf<FilePhase>(FilePhase.Choosing) }
    var isNotSaved by remember(phase) { mutableStateOf(false) }
    var hasNoApp by remember(phase) { mutableStateOf(false) }
    if (phase == FilePhase.Making) {
        KeepScreenOn()
        LaunchedEffect(Unit) { phase = phaseAfter(task.make()) }
    }
    val actions = FileActions(
        onStart = { if (task.mayStart()) phase = FilePhase.Making },
        onStop = { phase = FilePhase.Choosing },
        onSaved = { phase = FilePhase.Saved(it) },
        onNotSaved = { isNotSaved = it },
        onNoApp = { hasNoApp = true },
    )
    WindowPage(
        task.title,
        onClose = {
            // The iPhone copied the file to where the member put it, so the app's own copy can go.
            (phase as? FilePhase.Ready)?.takeIf { isApplePhone }?.let { forget(it.file) }
            onClose()
        },
        buttons = buttonsOf(phase, task, hasNoApp, actions),
        problem = if (isNotSaved) notSavedWords() else task.problem.takeIf { phase == FilePhase.Choosing },
        // A tap beside the window would lose the work.
        closesOnTapOutside = phase != FilePhase.Making,
        contentKey = phase::class.simpleName,
    ) {
        when (val step = phase) {
            FilePhase.Choosing -> choices()
            FilePhase.Making -> Working(task.working)
            is FilePhase.Ready -> FileIsReady(step.file, hasNoApp)
            is FilePhase.Saved -> FileOutcome(stringResource(Res.string.classicDownload__saved, step.fileName), hint = null)
            is FilePhase.Failed -> Fault(step.fault)
        }
    }
}

/** What the buttons do. */
private class FileActions(
    val onStart: () -> Unit,
    val onStop: () -> Unit,
    val onSaved: (fileName: String) -> Unit,
    val onNotSaved: (Boolean) -> Unit,
    val onNoApp: () -> Unit,
)

/** The buttons of [phase], or null for a step that only has the window's own Close. */
private fun buttonsOf(phase: FilePhase, task: FileTask, hasNoApp: Boolean, actions: FileActions): (@Composable () -> Unit)? =
    when (phase) {
        FilePhase.Choosing -> ({ MainButton(task.submit, actions.onStart) })
        FilePhase.Making -> ({ QuietButton(stringResource(Res.string.classicDownload__stop), actions.onStop) })
        is FilePhase.Ready -> ({ FileButtons(phase.file, hasNoApp, actions.onNoApp, actions.onNotSaved, actions.onSaved) })
        is FilePhase.Saved -> null
        is FilePhase.Failed -> when (phase.fault) {
            FileFault.NOT_OPEN -> null
            // The same PDF would fail again, so the way on is another format.
            FileFault.NO_PDF -> task.otherFormat?.let { other ->
                {
                    MainButton(other.words, {
                        other.onPick()
                        actions.onStart()
                    })
                }
            }
            else -> ({ MainButton(stringResource(Res.string.classicDownload__tryAgain), actions.onStart) })
        }
    }

/** What the window says while it works; a screen reader reads it out. */
@Composable
private fun Working(words: String) = Text(
    words,
    Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
    style = GhemotocText.body,
    color = GhemotocTokens.colors.body,
    textAlign = fileWordsAlign,
)

/** What went wrong and what to do about it. */
@Composable
private fun Fault(fault: FileFault) = when (fault) {
    FileFault.NO_CONNECTION ->
        FileOutcome(stringResource(Res.string.appDownload__noConnection), stringResource(Res.string.appDownload__checkConnection))
    FileFault.NO_PDF -> FileOutcome(stringResource(Res.string.classicDownload__noPdf__letters), hint = null)
    FileFault.NOT_OPEN -> FileOutcome(stringResource(Res.string.classicDownload__unavailable), hint = null)
    FileFault.NOT_MADE ->
        FileOutcome(stringResource(Res.string.classicDownload__notMade), stringResource(Res.string.classicDownload__nothingSavedTryAgain))
}
