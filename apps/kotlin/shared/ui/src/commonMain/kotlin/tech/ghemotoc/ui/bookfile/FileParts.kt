/*
 * What every window that makes a file ends with: the file is ready, Open and Save, or why there is
 * none (S1-E16-32; boards B29f to B29i). A classic and the member's own work share it (S1-E16-41).
 * Who calls it: DownloadSteps.kt and FileWindow.kt.
 * What it calls next: BookWindows for the phone's own windows.
 */
package tech.ghemotoc.ui.bookfile

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import okio.FileSystem
import okio.IOException
import okio.SYSTEM
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.platform.BookSaveOutcome
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.platform.rememberBookWindows
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__noApp
import tech.ghemotoc.ui.resources.appDownload__notSaved
import tech.ghemotoc.ui.resources.appDownload__open
import tech.ghemotoc.ui.resources.appDownload__ready
import tech.ghemotoc.ui.resources.appDownload__readyHint
import tech.ghemotoc.ui.resources.appDownload__save
import tech.ghemotoc.ui.resources.appDownload__saveOrOpen
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Apple's windows have their words in the middle, Android's at the start (boards B29f of both). */
internal val fileWordsAlign: TextAlign get() = if (isApplePhone) TextAlign.Center else TextAlign.Start

/** "Rain.pdf is ready", and what to do with it. @param hasNoApp true after Open found no app for it. */
@Composable
internal fun FileIsReady(file: BookFile, hasNoApp: Boolean) = FileOutcome(
    stringResource(Res.string.appDownload__ready, file.name),
    stringResource(if (hasNoApp) Res.string.appDownload__noApp else Res.string.appDownload__readyHint),
)

/** Above the buttons when the phone couldn't keep the file. */
@Composable
internal fun notSavedWords(): String = stringResource(Res.string.appDownload__notSaved)

/** Takes the app's own copy away; the next download and the phone itself clear what is left. */
internal fun forget(file: BookFile) {
    try {
        FileSystem.SYSTEM.delete(file.path)
    } catch (_: IOException) {
        // The phone cleared it already, or will.
    }
}

/** One bold line and a line under it, read out at once. */
@Composable
internal fun FileOutcome(words: String, hint: String?) {
    Column(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Assertive },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        Text(
            words,
            Modifier.fillMaxWidth(),
            style = GhemotocText.label,
            color = GhemotocTokens.colors.heading,
            textAlign = fileWordsAlign,
        )
        if (hint != null) {
            Text(
                hint,
                Modifier.fillMaxWidth(),
                style = GhemotocText.body,
                color = GhemotocTokens.colors.body,
                textAlign = fileWordsAlign,
            )
        }
    }
}

/** Open and Save; on an iPhone one button, because Apple's one window does both. */
@Composable
internal fun FileButtons(
    file: BookFile,
    hasNoApp: Boolean,
    onNoApp: () -> Unit,
    onNotSaved: (Boolean) -> Unit,
    onSaved: (fileName: String) -> Unit,
) {
    val windows = rememberBookWindows { outcome ->
        if (outcome == BookSaveOutcome.SAVED) onSaved(file.name) else onNotSaved(true)
    }
    val open = { if (!windows.open(file)) onNoApp() }
    val save = {
        onNotSaved(false)
        windows.save(file)
    }
    when {
        !windows.hasSaveWindow -> MainButton(stringResource(Res.string.appDownload__saveOrOpen), open)
        hasNoApp -> MainButton(stringResource(Res.string.appDownload__save), save)
        else -> {
            MainButton(stringResource(Res.string.appDownload__open), open)
            QuietButton(stringResource(Res.string.appDownload__save), save)
        }
    }
}
