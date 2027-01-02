/*
 * The words lists of stories use: orders, filters, counts and the line under a title (APPS-HUB-5).
 * Who calls it: Search, Browse, a full list and Classics.
 * What it calls next: the website's own texts.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.database.CompletionStatus
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__website__trending
import tech.ghemotoc.ui.resources.discovery__card__chapters
import tech.ghemotoc.ui.resources.discovery__classicsPage__kicker
import tech.ghemotoc.ui.resources.discovery__classicsPage__shelf__en
import tech.ghemotoc.ui.resources.discovery__classicsPage__shelf__ro
import tech.ghemotoc.ui.resources.discovery__lists__completed
import tech.ghemotoc.ui.resources.discovery__lists__cookbooks
import tech.ghemotoc.ui.resources.discovery__lists__following
import tech.ghemotoc.ui.resources.discovery__lists__new
import tech.ghemotoc.ui.resources.discovery__lists__picked
import tech.ghemotoc.ui.resources.discovery__lists__popular
import tech.ghemotoc.ui.resources.discovery__lists__rising
import tech.ghemotoc.ui.resources.discovery__lists__search
import tech.ghemotoc.ui.resources.discovery__lists__tag
import tech.ghemotoc.ui.resources.discovery__seeAll__completed
import tech.ghemotoc.ui.resources.discovery__seeAll__count
import tech.ghemotoc.ui.resources.discovery__seeAll__ongoing
import tech.ghemotoc.ui.resources.discovery__sort__newest
import tech.ghemotoc.ui.resources.discovery__sort__relevance
import tech.ghemotoc.ui.resources.discovery__sort__title_az
import tech.ghemotoc.ui.resources.library__shelves__mine__completed
import tech.ghemotoc.ui.resources.library__shelves__mine__ongoing
import tech.ghemotoc.ui.resources.people__overview__stories
import tech.ghemotoc.ui.resources.reading__storyPage__poemCountFact
import tech.ghemotoc.ui.resources.search__filters__lengths__long
import tech.ghemotoc.ui.resources.search__filters__lengths__short
import tech.ghemotoc.ui.resources.search__filters__sort__popular
import tech.ghemotoc.ui.resources.search__filters__sort__updated
import tech.ghemotoc.ui.resources.writing__rating__13_plus
import tech.ghemotoc.ui.resources.writing__rating__16_plus
import tech.ghemotoc.ui.resources.writing__rating__18_plus
import tech.ghemotoc.ui.resources.writing__rating__all_ages
import tech.ghemotoc.ui.story.categoryName
import tech.ghemotoc.ui.teamtexts.pluralStringResource
import tech.ghemotoc.ui.teamtexts.stringResource

/** An order's name. */
internal fun sortName(sort: StorySort): StringResource = when (sort) {
    StorySort.BestMatch -> Res.string.discovery__sort__relevance
    StorySort.MostRead -> Res.string.search__filters__sort__popular
    StorySort.NewestChapter -> Res.string.search__filters__sort__updated
    StorySort.NewestStory -> Res.string.discovery__sort__newest
    StorySort.TitleAZ -> Res.string.discovery__sort__title_az
}

/** The orders a list offers; best match means something only for a search. */
internal fun sortsFor(kind: StoryListKind): List<StorySort> =
    if (kind == StoryListKind.Search) StorySort.entries else StorySort.entries - StorySort.BestMatch

/** "Ongoing" or "Completed" for a list or a filter, so about several stories: "Terminées" in French. */
internal fun completionName(completion: CompletionStatus): StringResource = when (completion) {
    CompletionStatus.ONGOING -> Res.string.discovery__seeAll__ongoing
    CompletionStatus.COMPLETED -> Res.string.discovery__seeAll__completed
}

/** "Under 10 chapters" or "10 chapters or more". */
internal fun lengthName(length: StoryLength): StringResource = when (length) {
    StoryLength.Short -> Res.string.search__filters__lengths__short
    StoryLength.Long -> Res.string.search__filters__lengths__long
}

/** A rating's name. */
internal fun ratingName(rating: StoryRating): StringResource = when (rating) {
    StoryRating.ALL_AGES -> Res.string.writing__rating__all_ages
    StoryRating.V13_PLUS -> Res.string.writing__rating__13_plus
    StoryRating.V16_PLUS -> Res.string.writing__rating__16_plus
    StoryRating.V18_PLUS -> Res.string.writing__rating__18_plus
}

/** The name of the rating the database sent, or null for one this version doesn't know. */
internal fun ratingName(rating: String?): StringResource? = when (rating) {
    "all_ages" -> ratingName(StoryRating.ALL_AGES)
    "13_plus" -> ratingName(StoryRating.V13_PLUS)
    "16_plus" -> ratingName(StoryRating.V16_PLUS)
    "18_plus" -> ratingName(StoryRating.V18_PLUS)
    else -> null
}

/** "Ongoing" or "Completed" as the database sent it, or null for a word this version doesn't know. */
internal fun completionName(completion: String?): StringResource? = when (completion) {
    "ongoing" -> Res.string.library__shelves__mine__ongoing
    // Not the filter's word: this one is about one story, "Terminée" in French.
    "completed" -> Res.string.library__shelves__mine__completed
    else -> null
}

/** A list's title. */
@Composable
internal fun listTitle(request: StoryListRequest): String = listTitle(request.kind, request.key, request.language)

/** The same, from the list's parts. */
@Composable
internal fun listTitle(kind: StoryListKind, key: String? = null, language: String? = null): String = when (kind) {
    StoryListKind.Following -> stringResource(Res.string.discovery__lists__following)
    StoryListKind.Trending -> stringResource(Res.string.common__website__trending)
    StoryListKind.Popular -> stringResource(Res.string.discovery__lists__popular)
    StoryListKind.Picked -> stringResource(Res.string.discovery__lists__picked)
    StoryListKind.Rising -> stringResource(Res.string.discovery__lists__rising)
    StoryListKind.Completed -> stringResource(Res.string.discovery__lists__completed)
    StoryListKind.Newest -> stringResource(Res.string.discovery__lists__new)
    StoryListKind.Classics -> stringResource(classicsName(language))
    StoryListKind.Tag -> stringResource(Res.string.discovery__lists__tag, key.orEmpty())
    StoryListKind.Search -> stringResource(Res.string.discovery__lists__search, key.orEmpty())
    StoryListKind.Writer -> stringResource(Res.string.people__overview__stories)
    StoryListKind.Cookbooks -> stringResource(Res.string.discovery__lists__cookbooks)
    // The genre's page reads the name from the database; this stands in when that fails.
    StoryListKind.Genre -> key.orEmpty().replace('_', ' ').replaceFirstChar { it.uppercase() }
    // A category newer than this version still has a page, under its own address.
    StoryListKind.Category -> categoryName(key.orEmpty())?.let { stringResource(it) } ?: key.orEmpty()
}

/** "Romanian classics", or "Classics" for every language's. */
private fun classicsName(language: String?): StringResource = when (language) {
    "ro" -> Res.string.discovery__classicsPage__shelf__ro
    "en" -> Res.string.discovery__classicsPage__shelf__en
    else -> Res.string.discovery__classicsPage__kicker
}

/** The count above a list: null while it is read and when it is empty, because the message below says that. */
@Composable
internal fun foundCount(total: Int?): String? = total?.takeIf { it > 0 }?.let { storyCount(it) }

/** "312 stories". */
@Composable
internal fun storyCount(count: Int): String = pluralStringResource(Res.plurals.discovery__seeAll__count, count, count)

/** "15 chapters" or "15 poems", or null before the first one. */
@Composable
internal fun partCount(story: StoryCardAnswer): String? = partCount(story.chapterCount, story.isPoetry)

/** The same, from the number itself. */
@Composable
internal fun partCount(count: Int, isPoetry: Boolean): String? {
    if (count == 0) return null
    val words = if (isPoetry) Res.plurals.reading__storyPage__poemCountFact else Res.plurals.discovery__card__chapters
    return pluralStringResource(words, count, count)
}

/** "15 chapters · Everyone · Completed", for a list of one writer's stories (board C05). */
@Composable
internal fun storyFactsOfOneWriter(story: StoryCardAnswer): String =
    metaLine(storyFactsWithoutWriter(story), completionName(story.completionStatus)?.let { stringResource(it) })

/** "15 chapters · Everyone". */
@Composable
internal fun storyFactsWithoutWriter(story: StoryCardAnswer): String =
    metaLine(partCount(story), ratingName(story.rating)?.let { stringResource(it).keptTogether() })

/** "inkwolf · 15 chapters · Everyone". */
@Composable
internal fun storyFacts(story: StoryCardAnswer): String =
    metaLine(story.writer.shownName, storyFactsWithoutWriter(story))
