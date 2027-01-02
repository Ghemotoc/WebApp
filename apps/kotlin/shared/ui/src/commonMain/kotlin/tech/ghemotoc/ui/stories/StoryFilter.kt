/*
 * The Filter window of a list of stories, and the line above the list that opens it (S1-E16-18b;
 * boards A05, A08, A08b, B26b and B26c). It replaces the row of filter chips, which took three
 * lines of the page before the first story.
 * Who calls it: Search's results and a full list.
 * What it calls next: whatever the screen passes as onChange, with the new request.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.database.CompletionStatus
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickLink
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RemoveChip
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSearch__any
import tech.ghemotoc.ui.resources.appSearch__filter
import tech.ghemotoc.ui.resources.appSearch__showStories
import tech.ghemotoc.ui.resources.discovery__popularIn__label
import tech.ghemotoc.ui.resources.discovery__seeAll__clearFilters
import tech.ghemotoc.ui.resources.search__filters__language
import tech.ghemotoc.ui.resources.search__filters__length
import tech.ghemotoc.ui.resources.search__filters__mood
import tech.ghemotoc.ui.resources.search__filters__rating
import tech.ghemotoc.ui.resources.search__filters__sortBy
import tech.ghemotoc.ui.resources.search__filters__status
import tech.ghemotoc.ui.resources.search__understood__remove
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.story.nameIn
import tech.ghemotoc.ui.teamtexts.pluralStringResource
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Everyone, Young Adult and Adult (S1-E3-15). A list never holds a story above the reader's age. */
private val offeredRatings = listOf(StoryRating.ALL_AGES, StoryRating.V16_PLUS, StoryRating.V18_PLUS)

/** What the line and the window work on. @property change shows the list with other filters. */
internal class StoryFilterState(
    val request: StoryListRequest,
    val choices: FilterChoices,
    val change: (StoryListRequest) -> Unit,
)

/**
 * How many stories there are and the way to the filters; under it the filters that are on.
 *
 * @param words "24 stories", or null while the list is read. An empty list has no count: the message
 *   below says it.
 */
@Composable
internal fun StoryListHead(filter: StoryFilterState, words: String?, onOpenFilter: () -> Unit) {
    Column(Modifier.fillMaxWidth()) {
        CountLine(words) {
            LinkButton(stringResource(Res.string.appSearch__filter), onOpenFilter)
        }
        val filtersOn = filtersOn(filter)
        if (filtersOn.isNotEmpty()) {
            ChipRow {
                filtersOn.forEach { on ->
                    val spokenName = stringResource(Res.string.search__understood__remove, on.name)
                    RemoveChip(on.name, spokenName) { filter.change(on.without) }
                }
            }
        }
    }
}

/**
 * "24 stories" and, at the end of the line, the way to change the list. With large text the two
 * stand under each other, so that the count is never cut into letters.
 *
 * @param count null while the list is read.
 */
@Composable
internal fun CountLine(count: String?, action: @Composable () -> Unit) {
    if (hasLargeText()) {
        Column(Modifier.fillMaxWidth()) {
            if (count != null) Text(count, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
            action()
        }
        return
    }
    Row(
        Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(count.orEmpty(), Modifier.weight(1f), style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        action()
    }
}

/** A filter in use. @property without the list once it is taken off. */
private class FilterOn(val name: String, val without: StoryListRequest)

/** The filters in use, in the window's order. */
@Composable
private fun filtersOn(filter: StoryFilterState): List<FilterOn> {
    val request = filter.request
    val language = interfaceLanguage()
    return listOfNotNull(
        request.completion?.let { FilterOn(stringResource(completionName(it)), request.copy(completion = null)) },
        request.mood?.let { slug ->
            FilterOn(filter.choices.moods.firstOrNull { it.slug == slug }?.nameIn(language) ?: slug, request.copy(mood = null))
        },
        request.language?.takeIf { request.canPickLanguage }?.let { FilterOn(languageName(it, language), request.copy(language = null)) },
        request.rating?.let { FilterOn(stringResource(ratingName(it)), request.copy(rating = null)) },
        request.length?.let { FilterOn(stringResource(lengthName(it)), request.copy(length = null)) },
    )
}

/**
 * The window. A pick changes the list at once, so the button says how many stories are left and only
 * closes the window.
 *
 * @param total null while the list is read again; the button then keeps the number before it.
 */
@Composable
internal fun StoryFilterWindow(filter: StoryFilterState, total: Int?, onClose: () -> Unit) {
    var lastTotal by remember { mutableIntStateOf(total ?: 0) }
    if (total != null) lastTotal = total
    WindowPage(
        stringResource(Res.string.appSearch__filter),
        onClose,
        buttons = {
            MainButton(pluralStringResource(Res.plurals.appSearch__showStories, lastTotal, lastTotal), onClose)
            if (filter.request.isFiltered) {
                QuietButton(
                    stringResource(Res.string.discovery__seeAll__clearFilters),
                    onClick = { filter.change(filter.request.withoutFilters()) },
                )
            }
        },
    ) {
        Column { FilterRows(filter) }
    }
}

/** The rows of the window. A row with nothing to choose between isn't there. */
@Composable
private fun FilterRows(filter: StoryFilterState) {
    val request = filter.request
    val countries = filter.choices.countries
    if (request.kind == StoryListKind.Popular && countries.isNotEmpty()) {
        PickRow(stringResource(Res.string.discovery__popularIn__label), popularPlaceChoices(countries), request.key) {
            filter.change(request.copy(key = it))
        }
    }
    SortRow(request, filter.change)
    // The Completed list holds only finished stories.
    if (request.kind != StoryListKind.Completed) {
        AnyRow(Res.string.search__filters__status, CompletionStatus.entries, request.completion, { stringResource(completionName(it)) }) {
            filter.change(request.copy(completion = it))
        }
    }
    val language = interfaceLanguage()
    AnyRow(Res.string.search__filters__mood, filter.choices.moods.map { it.slug }, request.mood, { slug ->
        filter.choices.moods.first { it.slug == slug }.nameIn(language)
    }) { filter.change(request.copy(mood = it)) }
    if (request.canPickLanguage) {
        val languages = filter.choices.languages.sortedBy { languageName(it, language) }
        AnyRow(Res.string.search__filters__language, languages, request.language, { languageName(it, language) }) {
            filter.change(request.copy(language = it))
        }
    }
    AnyRow(Res.string.search__filters__rating, offeredRatings, request.rating, { stringResource(ratingName(it)) }) {
        filter.change(request.copy(rating = it))
    }
    CompositionLocalProvider(LocalHasLineUnder provides false) {
        AnyRow(Res.string.search__filters__length, StoryLength.entries, request.length, { stringResource(lengthName(it)) }) {
            filter.change(request.copy(length = it))
        }
    }
}

/** The orders of the list. */
@Composable
private fun SortRow(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) =
    PickRow(stringResource(Res.string.search__filters__sortBy), sortChoices(request.kind), request.sort) {
        onChange(request.copy(sort = it))
    }

/** The same orders as a link above a list that has no filters: one writer's stories are few. */
@Composable
internal fun SortLink(request: StoryListRequest, onChange: (StoryListRequest) -> Unit) =
    PickLink(stringResource(Res.string.search__filters__sortBy), sortChoices(request.kind), request.sort) {
        onChange(request.copy(sort = it))
    }

/** The orders with their names. */
@Composable
private fun sortChoices(kind: StoryListKind): List<PickChoice<StorySort>> =
    sortsFor(kind).map { PickChoice(it, stringResource(sortName(it))) }

/** A filter with "Any" first; without a choice there is no row. @param nameOf a choice's name. */
@Composable
private fun <Value : Any> AnyRow(
    name: StringResource,
    choices: List<Value>,
    picked: Value?,
    nameOf: @Composable (Value) -> String,
    onPick: (Value?) -> Unit,
) {
    if (choices.isEmpty()) return
    val any = PickChoice<Value?>(null, stringResource(Res.string.appSearch__any))
    PickRow(stringResource(name), listOf(any) + choices.map { PickChoice<Value?>(it, nameOf(it)) }, picked, onPick)
}
