/*
 * Search in the forums, or in one of them (S1-E16-24; boards F02 and F02b).
 * Who calls it: RouteScreen, for the route ForumSearch.
 * What it calls next: the thread, at the post that was found.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.keptApart
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickLink
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.inbox.words
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__posts
import tech.ghemotoc.ui.resources.appForums__resultCount
import tech.ghemotoc.ui.resources.appForums__saidLine
import tech.ghemotoc.ui.resources.appForums__searchThisForum
import tech.ghemotoc.ui.resources.forums__list__heading
import tech.ghemotoc.ui.resources.forums__search__sortLabel
import tech.ghemotoc.ui.resources.forums__search__sort__best
import tech.ghemotoc.ui.resources.forums__search__sort__newest
import tech.ghemotoc.ui.resources.forums__search__sort__replies
import tech.ghemotoc.ui.resources.forums__search__title
import tech.ghemotoc.ui.resources.forums__search__tooShort
import tech.ghemotoc.ui.search.NothingFound
import tech.ghemotoc.ui.search.SearchFieldWords
import tech.ghemotoc.ui.search.TypedSearch
import tech.ghemotoc.ui.search.TypedSearchBar
import tech.ghemotoc.ui.search.foundItems
import tech.ghemotoc.ui.state.PagedLoader
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.CountLine
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What is looked for. @property words the search; @property order how the results stand. */
data class ForumSearchRequest(val words: String, val order: FoundOrder)

/** Keeps the search while a thread is open on top. @param forumSlug only this forum, or null for each one. */
class ForumSearchViewModel(backend: GhemotocBackend, language: String, forumSlug: String?) : ViewModel() {
    private val forums = ForumRepository(backend.calls, language)
    private var order = FoundOrder.Best

    /** What was found: threads and posts together. */
    val found = PagedLoader<ForumSearchRequest, FoundPostAnswer>(
        viewModelScope,
        backend.session.signInState,
        idOf = { it.id },
    ) { request, _, offset -> forums.search(request.words, forumSlug, request.order, offset) }

    /** The field. */
    val search = TypedSearch { words -> found.show(words?.let { ForumSearchRequest(it, order) }) }

    /** Lists the same results in another order. */
    fun sort(by: FoundOrder) {
        order = by
        found.request.value?.let { found.show(it.copy(order = by)) }
    }
}

/** The page. @param modifier size and padding from the frame. */
@Composable
fun ForumSearchScreen(forumSlug: String?, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "forum-search-$forumSlug-$language") { ForumSearchViewModel(backend, language, forumSlug) }
    val state by model.found.state.collectAsStateWithLifecycle()
    val request by model.found.request.collectAsStateWithLifecycle()
    val name = stringResource(if (forumSlug == null) Res.string.forums__search__title else Res.string.appForums__searchThisForum)
    val words = SearchFieldWords(name, name, stringResource(Res.string.forums__search__tooShort))
    val failedTries = rememberFailedTries(state)
    ListPage(modifier.imePadding(), bar = { TypedSearchBar(model.search, words) }) {
        val searched = request ?: return@ListPage
        if ((state as? ScreenState.Ready)?.value?.items?.isEmpty() == true) {
            return@ListPage StartPage { NothingFound(searched.words, Modifier) }
        }
        PageList {
            (state as? ScreenState.Ready)?.value?.total?.takeIf { it > 0 }?.let { total ->
                item(key = "head") { FoundHead(total, searched.order, model::sort) }
            }
            val nothing = @Composable { NothingFound(searched.words) }
            foundItems(state, failedTries, "found", model.found::tryAgain, model.found::loadMore, name, nothing) { listed ->
                group("threads", Res.string.forums__list__heading, listed.items.filter { it.isThread }, searched.words)
                group("posts", Res.string.appForums__posts, listed.items.filterNot { it.isThread }, searched.words)
            }
        }
    }
}

/** "5 results" and the order. */
@Composable
private fun FoundHead(total: Int, order: FoundOrder, onPick: (FoundOrder) -> Unit) = PageSection {
    val choices = listOf(
        PickChoice(FoundOrder.Best, stringResource(Res.string.forums__search__sort__best)),
        PickChoice(FoundOrder.Newest, stringResource(Res.string.forums__search__sort__newest)),
        PickChoice(FoundOrder.Replies, stringResource(Res.string.forums__search__sort__replies)),
    )
    CountLine(resultCount(total)) { PickLink(stringResource(Res.string.forums__search__sortLabel), choices, order, onPick) }
}

/** "5 results". */
@Composable
internal fun resultCount(total: Int): String = pluralStringResource(Res.plurals.appForums__resultCount, total, total)

/** The threads or the posts found, under their name. */
private fun LazyListScope.group(key: String, title: StringResource, items: List<FoundPostAnswer>, words: String) {
    if (items.isEmpty()) return
    item(key = "$key-title") { PageSection(top = GhemotocSpace.large) { SectionTitle(stringResource(title)) } }
    pageRows(items, key = { "$key-${it.threadNumber}-${it.postNumber}" }) { FoundRow(it, words) }
}

/** A thread with its forum and replies, or a post with its writer and words. */
@Composable
internal fun FoundRow(found: FoundPostAnswer, words: String) {
    val navigator = LocalAppNavigator.current
    val snippet = found.snippet?.let { plainWords(it) }
    val line = when {
        found.isThread -> metaLine(found.forumName, repliesText(found.replyCount))
        snippet != null -> stringResource(Res.string.appForums__saidLine, keptApart(personName(found.author)), keptApart(snippet))
        else -> personName(found.author)
    }
    val route = AppRoute.Thread(found.threadNumber, found.postNumber.takeUnless { found.isThread })
    RowTo(route) {
        ListRow(found.threadTitle, line, titleLook(), onOpen = { navigator.open(route) }, end = timeAtEnd(found.createdAt), marked = words)
    }
}
