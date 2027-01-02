/*
 * What stands around a story, as on the website's story page: its ranks, the lists that hold it,
 * more by the writer and stories like it (S1-E16-107).
 * Who calls it: StoryPageLoader fills it; StoryAroundSections draws it.
 * What it calls next: story_tag_ranks(), story_rank_place(), story_list_links(), more_by_writer()
 * and stories_like_this(). They decide which stories a reader may see (blocks, ratings, private
 * stories), so nothing is filtered again here.
 */
package tech.ghemotoc.ui.story

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.MoreByWriterRpc
import tech.ghemotoc.core.database.StoriesLikeThisRpc
import tech.ghemotoc.core.database.StoryListLinksRpc
import tech.ghemotoc.core.database.StoryRankPlaceRpc
import tech.ghemotoc.core.database.StoryTagRanksRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.Genre
import tech.ghemotoc.data.Mood
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListKind

/** One row of story_tag_ranks(). A tag too small to rank has no rank and no badge. */
@Serializable
data class StoryTagRank(
    @SerialName("tag_name") val tagName: String,
    @SerialName("tag_rank") val rank: Int? = null,
    @SerialName("stories_in_tag") val storiesInTag: Int? = null,
    @SerialName("is_badge") val isBadge: Boolean = false,
)

/** The answer of story_rank_place(): the story's place in its kind of writing. */
@Serializable
data class StoryCategoryPlace(val place: Int, @SerialName("category_slug") val categorySlug: String)

/** One row of story_list_links(): a list page that holds this story. */
@Serializable
data class StoryListLink(
    @SerialName("category_slug") val categorySlug: String? = null,
    @SerialName("genre_slug") val genreSlug: String? = null,
    @SerialName("mood_slug") val moodSlug: String? = null,
) {
    /** The app's list for this link: by genre when it names one, else by kind of writing. */
    val listKind: StoryListKind get() = if (genreSlug != null) StoryListKind.Genre else StoryListKind.Category

    /** The genre or the category the list is of; null when the link names neither (no row then). */
    val listKey: String? get() = genreSlug ?: categorySlug

    /** The website leaves out "fiction, genre fiction, mood": the shorter list says the same. */
    val repeatsShorter: Boolean get() = genreSlug != null && genreSlug == categorySlug && moodSlug != null
}

/** The answer of more_by_writer() and stories_like_this(). */
@Serializable
data class StorySuggestionRow(val stories: List<StoryCardAnswer> = emptyList())

/**
 * Everything around one story. An empty part is not shown.
 *
 * @property tagRanks the tags the story ranks in, best first.
 * @property genres and [moods] the names for [links]; empty when they couldn't be read.
 */
data class StoryAround(
    val tagRanks: List<StoryTagRank> = emptyList(),
    val categoryPlace: StoryCategoryPlace? = null,
    val links: List<StoryListLink> = emptyList(),
    val genres: List<Genre> = emptyList(),
    val moods: List<Mood> = emptyList(),
    val moreByWriter: List<StoryCardAnswer> = emptyList(),
    val likeThis: List<StoryCardAnswer> = emptyList(),
)

/** The badges among [ranks], best rank first, as the website orders them. */
fun shownRanks(ranks: List<StoryTagRank>): List<StoryTagRank> = ranks.filter { it.isBadge }.sortedBy { it.rank ?: 0 }

/**
 * Reads what stands around [storySlug]. A part that can't be read is left out: the story itself
 * is already on screen, and the website does the same.
 *
 * @param genres and [moods] read the names of genres and moods.
 */
suspend fun DatabaseCalls.storyAround(
    storySlug: String,
    genres: suspend () -> List<Genre>,
    moods: suspend () -> List<Mood>,
): StoryAround = coroutineScope {
    // Step 1: ask everything side by side.
    val ranks = async {
        read(StoryTagRanksRpc.NAME, StoryTagRanksRpc.Args(storySlug), StoryTagRanksRpc.Args.serializer(), ListSerializer(StoryTagRank.serializer()))
    }
    val place = async {
        read(StoryRankPlaceRpc.NAME, StoryRankPlaceRpc.Args(storySlug), StoryRankPlaceRpc.Args.serializer(), StoryCategoryPlace.serializer().nullable)
    }
    val links = async {
        read(StoryListLinksRpc.NAME, StoryListLinksRpc.Args(storySlug), StoryListLinksRpc.Args.serializer(), ListSerializer(StoryListLink.serializer()))
    }
    val moreBy = async {
        read(MoreByWriterRpc.NAME, MoreByWriterRpc.Args(storySlug), MoreByWriterRpc.Args.serializer(), StorySuggestionRow.serializer())
    }
    val likeThis = async {
        read(StoriesLikeThisRpc.NAME, StoriesLikeThisRpc.Args(storySlug), StoriesLikeThisRpc.Args.serializer(), StorySuggestionRow.serializer())
    }

    // Step 2: the names are only needed when there are links to name.
    val shownLinks = links.await().orEmpty().filter { !it.repeatsShorter && it.listKey != null }
    val hasLinks = shownLinks.isNotEmpty()
    StoryAround(
        tagRanks = shownRanks(ranks.await().orEmpty()),
        categoryPlace = place.await(),
        links = shownLinks,
        genres = if (hasLinks) genres() else emptyList(),
        moods = if (hasLinks) moods() else emptyList(),
        moreByWriter = moreBy.await()?.stories.orEmpty(),
        likeThis = likeThis.await()?.stories.orEmpty(),
    )
}

/** One read that may fail quietly: the answer, or null. */
private suspend fun <A, R> DatabaseCalls.read(
    name: String,
    args: A,
    argsSerializer: KSerializer<A>,
    result: KSerializer<R>,
): R? = (call(name, args, argsSerializer, result) as? DataResult.Success)?.value
