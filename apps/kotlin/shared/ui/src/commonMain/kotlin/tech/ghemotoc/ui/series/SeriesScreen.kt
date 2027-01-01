/*
 * The books of a series, in order; or a new series that starts with one story (S1-E16-28; boards
 * E39 and E39b).
 * Who calls it: RouteScreen for AppRoute.StorySeries; the row "Series" on a story's own page.
 * What it calls next: SeriesModel; AddStoryWindow; SeriesMenu for its name and deleting it; JoinPages when a book
 * brings something.
 */
package tech.ghemotoc.ui.series

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.atlas.ItemMenu
import tech.ghemotoc.ui.components.BottomBar
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.navigation.TakesWholeScreen
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__series__bookRow
import tech.ghemotoc.ui.resources.appAtlas__series__changeFailed
import tech.ghemotoc.ui.resources.appAtlas__series__earlier
import tech.ghemotoc.ui.resources.appAtlas__series__later
import tech.ghemotoc.ui.resources.appAtlas__series__make
import tech.ghemotoc.ui.resources.appAtlas__series__new
import tech.ghemotoc.ui.resources.appAtlas__series__onlyOne
import tech.ghemotoc.ui.resources.appAtlas__series__title
import tech.ghemotoc.ui.resources.atlas__bible__entry__more
import tech.ghemotoc.ui.resources.atlas__series__atlas__addStory
import tech.ghemotoc.ui.resources.atlas__series__atlas__books
import tech.ghemotoc.ui.resources.atlas__series__dialog__failed
import tech.ghemotoc.ui.resources.atlas__series__dialog__inAnotherSeries
import tech.ghemotoc.ui.resources.atlas__series__dialog__name
import tech.ghemotoc.ui.resources.atlas__series__dialog__nameRequired
import tech.ghemotoc.ui.resources.atlas__series__premiumNote
import tech.ghemotoc.ui.resources.atlas__series__settingsPanel__remove
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.write.storyFacts
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.write.WriteSkeleton
import tech.ghemotoc.ui.write.storyStage

/** The page. @param storySlug the story it was opened from. */
@Composable
internal fun SeriesScreen(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "series-$storySlug") { SeriesModel(backend, storySlug) }
    val page by model.loader.state.collectAsStateWithLifecycle()
    val state by model.state.collectAsStateWithLifecycle()
    val join = state.joining.firstOrNull()
    val content = (page as? ScreenState.Ready)?.value
    // The series page keeps the tab bar; making a series and adding a book have a button at the foot instead.
    if (join != null || (content != null && content.series == null)) TakesWholeScreen(AppRoute.StorySeries(storySlug))
    if (join != null) {
        // The next book starts with fresh answers.
        key(join.book.slug) { JoinPages(join, state, model, modifier) }
        return
    }
    var name by rememberSaveable { mutableStateOf("") }
    var isAdding by rememberSaveable { mutableStateOf(false) }
    var window by rememberSaveable { mutableStateOf<SeriesWindow?>(null) }
    val navigator = LocalAppNavigator.current
    val series = content?.series
    val fallback = stringResource(Res.string.appAtlas__series__title)
    val title = if (content != null && series == null) stringResource(Res.string.appAtlas__series__new) else series?.name
    // A window says itself why its change didn't save, and a new series does it at its foot.
    val notice = seriesFailure(state.failure, Res.string.appAtlas__series__changeFailed).takeIf { series != null && !isAdding && window == null }
    Box(modifier) {
        ListPage(
            Modifier.imePadding(),
            bar = {
                if (title != null || LocalDrawsBackButton.current) {
                    ScreenTopBar(title, buttons = { if (series != null) SeriesMenu(onOpen = { window = it }) })
                }
            },
            foot = if (content != null && series == null) ({ MakeBar(state) { model.make(name) } }) else null,
        ) {
            ListPageState(page, fallback, model.loader::tryAgain, { WriteSkeleton() }) { ready ->
                val books = ready.series?.books?.map { it.slug } ?: state.draftBooks
                val field: (@Composable () -> Unit)? = if (ready.series != null) null else ({ NameField(name) { name = it } })
                SeriesPage(ready, books, model, field, onAdd = { isAdding = true })
                if (isAdding) AddStoryWindow(ready, books, state, model, onClose = { isAdding = false })
                val open = window
                if (open != null && ready.series != null) {
                    SeriesWindows(open, ready.series, state, model, onClose = { window = null }, onDeleted = navigator::back)
                }
            }
        }
        Notice(notice, model::failureSeen, Modifier.align(Alignment.BottomCenter))
    }
}

/** Why something about a series didn't save. @param usual the words when there is nothing better to say. */
@Composable
internal fun seriesFailure(failure: DataResult.Failure?, usual: StringResource): String? {
    if (failure == null) return null
    val words = when (failure.hint) {
        // Says what a series is part of, without a price or a way to buy (Robert, 4 Dec 2026).
        "premium" -> Res.string.atlas__series__premiumNote
        "in_another_series" -> Res.string.atlas__series__dialog__inAnotherSeries
        "name_required" -> Res.string.atlas__series__dialog__nameRequired
        else -> usual
    }
    return stringResource(words)
}

@Composable
private fun NameField(name: String, onWrite: (String) -> Unit) = PageSection {
    TextField(stringResource(Res.string.atlas__series__dialog__name), name, onValueChange = { onWrite(it.take(LONGEST_SERIES_NAME)) })
}

/** "Make the series", with why it couldn't be made over it. */
@Composable
private fun MakeBar(state: SeriesState, onMake: () -> Unit) = BottomBar {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        seriesFailure(state.failure, Res.string.atlas__series__dialog__failed)?.let { ProblemLine(it) }
        ButtonGroup { MainButton(stringResource(Res.string.appAtlas__series__make), onMake, isResting = state.isBusy) }
    }
}

/** The field, the books and the way to add one. @param nameField null for a series that has its name. */
@Composable
private fun SeriesPage(
    content: SeriesContent,
    books: List<String>,
    model: SeriesModel,
    nameField: (@Composable () -> Unit)?,
    onAdd: () -> Unit,
) = PageList {
    if (nameField != null) item(key = "name") { nameField() }
    item(key = "books") { PageSection { SectionTitle(stringResource(Res.string.atlas__series__atlas__books)) } }
    // The rows go on into "Add a story", so the last book has a line under it too.
    items(books, key = { it }) { slug ->
        PageSection(top = GhemotocSpace.none) { BookRow(slug, books, content, model) }
    }
    item(key = "add") {
        PageSection(top = GhemotocSpace.none) {
            Column {
                LastRow { SettingRow(stringResource(Res.string.atlas__series__atlas__addStory), onOpen = onAdd) }
                HintLine(stringResource(Res.string.appAtlas__series__onlyOne))
            }
        }
    }
}

/** "2. Room 12, again", a line about it and what can be done with it. */
@Composable
private fun BookRow(slug: String, books: List<String>, content: SeriesContent, model: SeriesModel) {
    val place = books.indexOf(slug)
    val story = content.storyNamed(slug)
    val title = story?.title ?: content.series?.books?.firstOrNull { it.slug == slug }?.title.orEmpty()
    val lines = buildList {
        if (place > 0) add(stringResource(Res.string.appAtlas__series__earlier) to { model.move(slug, isEarlier = true) })
        if (place < books.lastIndex) add(stringResource(Res.string.appAtlas__series__later) to { model.move(slug, isEarlier = false) })
        // A new series needs its first story; a series that exists can lose any of them.
        if (content.series != null || books.size > 1) {
            add(stringResource(Res.string.atlas__series__settingsPanel__remove) to { model.takeOut(slug) })
        }
    }
    ListRow(
        stringResource(Res.string.appAtlas__series__bookRow, place + 1, title),
        story?.let { bookFacts(it) },
        titleLook(),
        onOpen = null,
        after = { if (lines.isNotEmpty()) ItemMenu(stringResource(Res.string.atlas__bible__entry__more, title), lines) },
    )
}

/** "3 chapters · Ongoing". */
@Composable
internal fun bookFacts(story: MyStory): String = metaLine(storyFacts(story), storyStage(story).text)
