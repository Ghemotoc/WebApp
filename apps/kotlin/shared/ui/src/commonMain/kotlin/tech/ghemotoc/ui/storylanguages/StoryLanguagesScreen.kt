/*
 * The languages of one of the member's own stories (S1-E16-40; board D08).
 * Who calls it: RouteScreen, for AppRoute.StoryLanguages, from Story settings.
 * What it calls next: StoryLanguagesModel; AddLanguageWindow; the chapters of the language tapped.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.StoryEdition
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__languages__chapters
import tech.ghemotoc.ui.resources.appWrite__languages__opensOriginal
import tech.ghemotoc.ui.resources.storyLanguages__add__heading
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__tooMany
import tech.ghemotoc.ui.resources.storyLanguages__page__heading
import tech.ghemotoc.ui.resources.storyLanguages__table__draft
import tech.ghemotoc.ui.resources.storyLanguages__table__original
import tech.ghemotoc.ui.resources.storyLanguages__table__published
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.stories.partCount
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param storySlug one of the member's stories. */
@Composable
fun StoryLanguagesScreen(storySlug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "story-languages-$storySlug") { StoryLanguagesModel(backend, storySlug) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    var isAdding by rememberSaveable { mutableStateOf(false) }
    RefreshOnReturn(model.loader)
    val name = stringResource(Res.string.storyLanguages__page__heading)
    ListPage(modifier, { ScreenTopBar(name) }) {
        ListPageState(state, name, model.loader::tryAgain, { RowsSkeleton() }) { page ->
            Editions(page, onAdd = { isAdding = true }) { navigator.open(pageOf(it)) }
            if (isAdding) {
                val close = {
                    isAdding = false
                    model.startOver()
                }
                AddLanguageWindow(page, model, close) { slug ->
                    close()
                    navigator.open(AppRoute.TranslationChapters(slug))
                }
            }
        }
    }
}

/** The original opens its chapters to write in; a translation opens them beside the original's. */
private fun pageOf(edition: StoryEdition): AppRoute =
    if (edition.isOriginal) AppRoute.StoryChapters(edition.slug) else AppRoute.TranslationChapters(edition.slug)

/** A row for each language, and the button that adds one. */
@Composable
private fun Editions(page: LanguagesPage, onAdd: () -> Unit, onOpen: (StoryEdition) -> Unit) = PageList {
    pageRows(page.editions.editions, key = { it.slug }) { edition ->
        TitleRow(languageNameHere(edition.languageCode), chaptersOf(edition), { onOpen(edition) }, end = statusOf(edition))
    }
    item(key = "add") {
        PageSection {
            Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(GhemotocSpace.medium)) {
                if (!page.isFull) ButtonGroup { QuietButton(stringResource(Res.string.storyLanguages__add__heading), onAdd) }
                if (page.isFull) FootLine(stringResource(Res.string.storyLanguages__add__problems__tooMany, page.editions.mostLanguages))
                FootLine(stringResource(Res.string.appWrite__languages__opensOriginal))
            }
        }
    }
}

/** A grey line under the button, in the middle like it. */
@Composable
private fun FootLine(words: String) =
    Text(words, Modifier.fillMaxWidth(), style = GhemotocText.meta.centered(), color = GhemotocTokens.colors.meta)

/** "3 chapters" for the original, "1 of 3 chapters" for a translation. */
@Composable
private fun chaptersOf(edition: StoryEdition): String {
    val total = edition.chaptersInStory
    if (edition.isOriginal || total == 0) return partCount(total, isPoetry = false).orEmpty()
    return pluralStringResource(Res.plurals.appWrite__languages__chapters, total, edition.chaptersPublished, total)
}

/** "Original", "Published" once readers can open a chapter, or "Draft". */
@Composable
private fun statusOf(edition: StoryEdition): RowEnd = RowEnd(
    stringResource(
        when {
            edition.isOriginal -> Res.string.storyLanguages__table__original
            edition.isPublic -> Res.string.storyLanguages__table__published
            else -> Res.string.storyLanguages__table__draft
        },
    ),
)
