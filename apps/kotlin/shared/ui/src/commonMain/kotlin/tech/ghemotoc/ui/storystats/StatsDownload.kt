/*
 * "Download CSV", the last row of Story stats (S1-E16-38; boards D22 and D23; the website's
 * StatsDownloadButton.tsx). The file is written on the phone from the numbers on the page.
 * Who calls it: StatsSections.
 * What it calls next: statsCsvText() for the words, then the phone's window to save or share it.
 */
package tech.ghemotoc.ui.storystats

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import kotlinx.coroutines.launch
import okio.Path
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.platform.BookSaveOutcome
import tech.ghemotoc.ui.platform.PhoneFile
import tech.ghemotoc.ui.platform.bookFolder
import tech.ghemotoc.ui.platform.rememberBookWindows
import tech.ghemotoc.ui.platform.writeFile
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__notSaved
import tech.ghemotoc.ui.resources.storyStats__download
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The numbers as a spreadsheet, in the app's temporary folder. */
private class StatsFile(override val name: String, override val path: Path) : PhoneFile {
    override val mediaType: String get() = "text/csv"
}

/**
 * The row. On an iPhone it opens Apple's share window, which also saves, so the row shows the share
 * icon there.
 *
 * @param fileName the file's name, from statsFileName().
 */
@Composable
internal fun StatsDownload(stats: StoryStats, words: StatsWords, fileName: String) {
    var hasFailed by remember { mutableStateOf(false) }
    val windows = rememberBookWindows { hasFailed = it == BookSaveOutcome.NOT_SAVED }
    val csvWords = statsCsvWords(stats, words)
    val folder = bookFolder()
    val scope = rememberCoroutineScope()
    fun download() {
        hasFailed = false
        scope.launch {
            val path = writeFile(folder, fileName, statsCsvText(stats, csvWords).encodeToByteArray())
            val file = path?.let { StatsFile(fileName, it) }
            when {
                file == null -> hasFailed = true
                windows.hasSaveWindow -> windows.save(file)
                else -> windows.open(file)
            }
        }
    }
    Column {
        SettingsGroup {
            row {
                ListRow(
                    stringResource(Res.string.storyStats__download),
                    line = null,
                    look = RowLook(GhemotocText.body, GhemotocTokens.colors.heading, GhemotocText.meta),
                    onOpen = ::download,
                    after = { if (windows.hasSaveWindow) ForwardArrow() else ShareIcon() },
                )
            }
        }
        if (hasFailed) ProblemLine(stringResource(Res.string.appDownload__notSaved))
    }
}

@Composable
private fun ShareIcon() =
    Icon(GhemotocIcons.Share, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.heading)
