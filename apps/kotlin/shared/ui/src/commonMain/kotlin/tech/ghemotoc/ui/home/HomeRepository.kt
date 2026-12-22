/*
 * Reads what Home shows from the database (APPS-HUB-1).
 * Who calls it: HomeLoader.
 * What it calls next: my_discover_cards() and browse_stories(), the functions behind the
 * website's Home and Discover. They already leave out ratings above the reader's age, blocked
 * writers and stories staff hid, so the app adds no rule of its own (CLAUDE.md rule 18).
 */
package tech.ghemotoc.ui.home

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import tech.ghemotoc.core.database.BrowseStoriesRpc
import tech.ghemotoc.core.database.MyDiscoverCardsRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListAnswer

/** A shelf holds at most 20 stories (DoD, design rules). */
private const val SHELF_SIZE = 20

private const val ROMANIAN = "ro"
private const val ENGLISH = "en"

/** Reads Home's lists. */
class HomeRepository(private val calls: DatabaseCalls) {
    /**
     * Home for the signed-in member.
     *
     * @param interfaceLanguage the app's language, "ro" or "en".
     * @return the content, or the first problem: a page missing a part without saying so would
     *   look as if the member had stopped reading or followed nobody.
     */
    suspend fun memberHome(interfaceLanguage: String): DataResult<HomeContent> = coroutineScope {
        // Step 1: the Continue reading card and the followed writers' stories, side by side.
        val cards = async { calls.call(MyDiscoverCardsRpc.NAME, null, DiscoverCardsAnswer.serializer()) }
        val followed = async { stories(kind = "following", languages = null) }
        val cardsAnswer = cards.await()
        val followedAnswer = followed.await()
        if (cardsAnswer is DataResult.Failure) return@coroutineScope cardsAnswer
        if (followedAnswer is DataResult.Failure) return@coroutineScope followedAnswer
        val continueReading = (cardsAnswer as DataResult.Success).value.continueReading
        val newChapters = (followedAnswer as DataResult.Success).value

        // Step 2: trending stories only when no followed writer has anything to read.
        if (newChapters.isNotEmpty()) {
            return@coroutineScope DataResult.Success(HomeContent.Member(continueReading, newChapters, emptyList()))
        }
        stories(kind = "trending", languages = memberLanguages(interfaceLanguage))
            .map { trending -> HomeContent.Member(continueReading, emptyList(), trending) }
    }

    /** Home for someone who isn't signed in: trending and completed stories in the app's language. */
    suspend fun visitorHome(interfaceLanguage: String): DataResult<HomeContent> = coroutineScope {
        val trending = async { stories(kind = "trending", languages = interfaceLanguage) }
        val completed = async { stories(kind = "completed", languages = interfaceLanguage) }
        val trendingAnswer = trending.await()
        val completedAnswer = completed.await()
        if (trendingAnswer is DataResult.Failure) return@coroutineScope trendingAnswer
        completedAnswer.map { completedStories ->
            HomeContent.Visitor((trendingAnswer as DataResult.Success).value, completedStories)
        }
    }

    /** One list of stories; [languages] is a comma-separated filter, or null for every language. */
    private suspend fun stories(kind: String, languages: String?): DataResult<List<StoryCardAnswer>> {
        // No page size: the generated number would go out as 20.0, which the database refuses for a
        // whole number. Its own default is 21, so the shelf keeps the first 20.
        val args = BrowseStoriesRpc.Args(listKind = kind, language = languages)
        return calls
            .call(BrowseStoriesRpc.NAME, args, BrowseStoriesRpc.Args.serializer(), StoryListAnswer.serializer())
            .map { it.stories.take(SHELF_SIZE) }
    }
}

/**
 * The languages a member reads in until the app can read their saved choice: a Romanian
 * interface adds English, as on the website (src/features/language/api/readingLanguages.ts).
 */
internal fun memberLanguages(interfaceLanguage: String): String =
    if (interfaceLanguage == ROMANIAN) "$ROMANIAN,$ENGLISH" else interfaceLanguage
