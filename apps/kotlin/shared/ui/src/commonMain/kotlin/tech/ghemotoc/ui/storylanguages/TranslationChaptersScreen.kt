/*
 * A story's chapters in one other language: what is translated, and a tap to go on
 * (S1-E16-40; the website's "Translate" page).
 * Who calls it: RouteScreen, for AppRoute.TranslationChapters, from the Languages page.
 * What it calls next: TranslationChaptersModel; TranslateChapterScreen for a chapter.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.TranslationChapter
import tech.ghemotoc.data.TranslationStage
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__notActive
import tech.ghemotoc.ui.resources.storyLanguages__chapters__empty
import tech.ghemotoc.ui.resources.storyLanguages__chapters__originalNotPublished
import tech.ghemotoc.ui.resources.storyLanguages__chapters__startFailed
import tech.ghemotoc.ui.resources.storyLanguages__chapters__status__draft
import tech.ghemotoc.ui.resources.storyLanguages__chapters__status__notStarted
import tech.ghemotoc.ui.resources.storyLanguages__chapters__status__published
import tech.ghemotoc.ui.resources.storyLanguages__chapters__status__scheduled
import tech.ghemotoc.ui.resources.storyLanguages__details__heading
import tech.ghemotoc.ui.resources.storyLanguages__page__heading
import tech.ghemotoc.ui.resources.storyLanguages__remove__button
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param editionSlug the translation's own address. */
@Composable
fun TranslationChaptersScreen(editionSlug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "translation-chapters-$editionSlug") { TranslationChaptersModel(backend, editionSlug) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val page = (state as? ScreenState.Ready)?.value
    val language = page?.let { languageNameHere(it.edition.languageCode) }
    ListPage(modifier, { ScreenTopBar(language, page?.edition?.title) }) {
        ListPageState(state, stringResource(Res.string.storyLanguages__page__heading), model.loader::tryAgain, { RowsSkeleton() }) { shown ->
            Chapters(shown, model) { chapter -> model.translate(chapter) { code -> navigator.open(AppRoute.TranslateChapter(code)) } }
            TranslationWindows(shown.edition, model, onRemoved = navigator::back)
        }
    }
}

/** The chapters of the original, then what changes the whole translation. */
@Composable
private fun Chapters(page: TranslationPage, model: TranslationChaptersModel, onOpen: (TranslationChapter) -> Unit) {
    val problem by model.couldNotStart.collectAsStateWithLifecycle()
    PageList {
        problem?.let { item(key = "problem") { PageSection { ProblemLine(startProblem(it)) } } }
        if (page.chapters.isEmpty()) {
            item(key = "empty") {
                PageSection(top = GhemotocSpace.section) { StartMessage(stringResource(Res.string.storyLanguages__chapters__empty)) }
            }
        }
        pageRows(page.chapters, key = { it.originalCode }) { chapter -> ChapterRow(chapter, page.originalLanguage) { onOpen(chapter) } }
        editionRows(page, model)
    }
}

/** A chapter under the original's name, with its title in this language. */
@Composable
private fun ChapterRow(chapter: TranslationChapter, originalLanguage: String?, onOpen: () -> Unit) {
    val name = chapterTitle(chapter.kind, chapter.shownNumber, chapter.originalTitle.trim(), isPoetry = false)
    val line = if (chapter.isOriginalPublished) chapter.title else stringResource(Res.string.storyLanguages__chapters__originalNotPublished)
    TitleRow(name, line, onOpen, languageCode = originalLanguage, end = RowEnd(stringResource(chapter.stage.word)))
}

/** The title and description in this language, and the removal. */
private fun LazyListScope.editionRows(page: TranslationPage, model: TranslationChaptersModel) = item(key = "edition") {
    PageSection(top = GhemotocSpace.section) {
        SettingsGroup {
            row { SettingRow(stringResource(Res.string.storyLanguages__details__heading), { model.open(TranslationWindow.Details) }) }
            row {
                SettingRow(
                    stringResource(Res.string.storyLanguages__remove__button, languageNameHere(page.edition.languageCode)),
                    { model.open(TranslationWindow.Remove) },
                    hasArrow = false,
                    color = GhemotocTokens.colors.warningText,
                )
            }
        }
    }
}

/** Why a chapter couldn't be started. */
@Composable
private fun startProblem(problem: DataProblem): String = stringResource(
    if (problem == DataProblem.NotAllowed) {
        Res.string.storyLanguages__add__problems__notActive
    } else {
        Res.string.storyLanguages__chapters__startFailed
    },
)

private val TranslationStage.word
    get() = when (this) {
        TranslationStage.NotStarted -> Res.string.storyLanguages__chapters__status__notStarted
        TranslationStage.Draft -> Res.string.storyLanguages__chapters__status__draft
        TranslationStage.Scheduled -> Res.string.storyLanguages__chapters__status__scheduled
        TranslationStage.Published -> Res.string.storyLanguages__chapters__status__published
    }
