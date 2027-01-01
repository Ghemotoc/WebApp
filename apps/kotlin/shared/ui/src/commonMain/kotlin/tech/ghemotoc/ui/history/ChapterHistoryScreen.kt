/*
 * The earlier versions of a chapter: a list, and one version to read, copy or bring back
 * (S1-E16-40; boards D20 and D20b).
 * Who calls it: RouteScreen, for AppRoute.ChapterHistory, from the editor's menu.
 * What it calls next: ChapterHistoryModel; the words are drawn as in "Compare versions".
 */
package tech.ghemotoc.ui.history

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.data.ChapterVersion
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.FullWindowPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.reader.ReaderSkeleton
import tech.ghemotoc.ui.reading.readingTextStyle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__restore
import tech.ghemotoc.ui.resources.editor__history__button
import tech.ghemotoc.ui.resources.editor__history__empty
import tech.ghemotoc.ui.resources.editor__history__kept
import tech.ghemotoc.ui.resources.editor__history__now
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.write.CopyButton
import tech.ghemotoc.ui.write.WritingLayout
import tech.ghemotoc.ui.write.editorInk
import tech.ghemotoc.ui.write.writingLayoutOf
import tech.ghemotoc.ui.write.ReadableText
import tech.ghemotoc.ui.write.paragraphsOf

/** The page. @param code one of the member's own chapters. */
@Composable
fun ChapterHistoryScreen(code: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "history-$code") { ChapterHistoryModel(backend, code) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val open by model.open.collectAsStateWithLifecycle()
    val name = stringResource(Res.string.editor__history__button)
    ListPage(modifier, { ScreenTopBar(name) }) {
        ListPageState(state, name, model.loader::tryAgain, { RowsSkeleton() }) { versions ->
            Versions(versions, onNow = navigator::back, model::show)
        }
    }
    // Restored: back in the editor, which shows the words and says where they come from.
    open?.let { VersionWindow(it, model) { model.restore(navigator::back) } }
}

/** "Now", which goes back to the draft, and each version under it. */
@Composable
private fun Versions(versions: List<ChapterVersion>, onNow: () -> Unit, onOpen: (ChapterVersion) -> Unit) = PageList {
    item(key = "now") {
        PageSection(top = GhemotocSpace.none) { SettingRow(stringResource(Res.string.editor__history__now), onNow) }
    }
    pageRows(versions, key = { it.id }) { version ->
        SettingRow(versionMoment(version.createdAt), { onOpen(version) }, value = version.reason.word?.let { stringResource(it) })
    }
    item(key = "kept") {
        val line = if (versions.isEmpty()) Res.string.editor__history__empty else Res.string.editor__history__kept
        PageSection { HintLine(stringResource(line)) }
    }
}

/** One version to read. */
@Composable
private fun VersionWindow(open: OpenVersion, model: ChapterHistoryModel, onRestore: () -> Unit) {
    val reading by LocalGhemotocBackend.current.readingSettings.state.collectAsStateWithLifecycle()
    val sheet by model.saver.sheet.collectAsStateWithLifecycle()
    val style = readingTextStyle(reading.settings, windowSize())
    val ink = editorInk(style.fontSize)
    val layout = (sheet as? ChapterSheet.Open)?.place?.let { writingLayoutOf(it.layout) } ?: WritingLayout.Prose
    val words = (open.words as? ScreenState.Ready)?.value
    val paragraphs = remember(words, layout, ink) {
        words?.let { paragraphsOf(it.body, layout, ink) }.orEmpty()
    }
    val moment = versionMoment(open.version.createdAt)
    FullWindowPage(
        moment,
        model::close,
        buttons = words?.let {
            {
                MainButton(stringResource(Res.string.appWrite__restore), onRestore, isResting = open.isBusy)
                CopyButton(it.title, paragraphs)
            }
        },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            // Over the text, because the buttons under it don't scroll away.
            open.answer?.problem?.let { ProblemLine(stringResource(it)) }
            when (val state = open.words) {
                is ScreenState.Ready -> ReadableText(state.value.title, paragraphs, style)
                is ScreenState.Problem -> CouldNotLoad(state.problem, failedTries = 0, { model.show(open.version) })
                else -> LoadingPlaceholder(moment) { ReaderSkeleton() }
            }
        }
    }
}
