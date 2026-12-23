/*
 * Reads what Home shows from the database (APPS-HUB-1).
 * Who calls it: HomeLoader.
 * What it calls next: my_discover_cards(), browse_stories() and the member's reading languages, behind the
 * website's Home and Discover. They already leave out ratings above the reader's age, blocked
 * writers and stories staff hid, so the app adds no rule of its own (CLAUDE.md rule 18).
 */
package tech.ghemotoc.ui.home

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.BrowseStoriesRpc
import tech.ghemotoc.core.database.CloseMemberHintRpc
import tech.ghemotoc.core.database.LandingPassageRpc
import tech.ghemotoc.core.database.MyDiscoverCardsRpc
import tech.ghemotoc.core.database.MyMemberHintsRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.ReadingLanguagesRepository
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.StoryListAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.defaultLanguages
import tech.ghemotoc.ui.stories.shelfOf

/**
 * Reads Home's lists.
 *
 * @param readNotice the step that still stands before writing, or null; see noticeOnHome().
 */
class HomeRepository(private val calls: DatabaseCalls, private val readNotice: suspend () -> HomeNotice? = { null }) {
    private val readingLanguages = ReadingLanguagesRepository(calls)

    /**
     * Home for the signed-in member.
     *
     * @param interfaceLanguage the app's language, "ro" or "en".
     * @return the content, or the first problem: a page missing a part without saying so would
     *   look as if the member had stopped reading or followed nobody.
     */
    suspend fun memberHome(interfaceLanguage: String): DataResult<HomeContent> = coroutineScope {
        // Step 1: the Continue reading card, the followed writers' stories and the tips, side by side.
        val cards = async { calls.call(MyDiscoverCardsRpc.NAME, null, DiscoverCardsAnswer.serializer()) }
        val followed = async { stories(StoryListKind.Following, languages = null) }
        val tips = async { hasTips() }
        val notice = async { readNotice() }
        val cardsAnswer = cards.await()
        val followedAnswer = followed.await()
        if (cardsAnswer is DataResult.Failure) return@coroutineScope cardsAnswer
        if (followedAnswer is DataResult.Failure) return@coroutineScope followedAnswer
        val continueReading = (cardsAnswer as DataResult.Success).value.continueReading
        val newChapters = (followedAnswer as DataResult.Success).value.stories

        // Step 2: the two shelves only when no followed writer has anything to read.
        if (newChapters.isNotEmpty()) {
            return@coroutineScope DataResult.Success(HomeContent.Member(continueReading, newChapters, shelves = null, tips.await(), notice.await()))
        }
        shelves(languagesToRead(interfaceLanguage))
            .map { shelves -> HomeContent.Member(continueReading, emptyList(), shelves, tips.await(), notice.await()) }
    }

    /** Whether the tips for new members are due; a page is whole without them, so a problem means no. */
    private suspend fun hasTips(): Boolean {
        val answer = calls.call(MyMemberHintsRpc.NAME, null, MemberHintsAnswer.serializer())
        return answer is DataResult.Success && areHomeTipsDue(answer.value)
    }

    /** Hides the tips for good. */
    suspend fun hideTips(): DataResult<Unit> {
        val args = CloseMemberHintRpc.Args(HOME_TIPS)
        return calls.call(CloseMemberHintRpc.NAME, args, CloseMemberHintRpc.Args.serializer(), CloseMemberHintRpc.result)
    }

    /**
     * The languages the member picked in Settings, or the app's default when none is picked. A
     * pick that can't be read also gives the default: trending stories are better than none.
     */
    private suspend fun languagesToRead(interfaceLanguage: String): String {
        val answer = readingLanguages.mine()
        val picked = if (answer is DataResult.Success) answer.value else emptyList()
        return picked.joinToString(",").ifEmpty { defaultLanguages(interfaceLanguage) }
    }

    /** Home for someone who isn't signed in: a passage and two shelves in the app's language. */
    suspend fun visitorHome(interfaceLanguage: String): DataResult<HomeContent> = coroutineScope {
        val passage = async { passage(interfaceLanguage) }
        shelves(interfaceLanguage).map { shelves -> HomeContent.Visitor(passage.await(), shelves) }
    }

    /** A passage from a classic; null when none fits or it can't be read, and Home goes without it. */
    private suspend fun passage(language: String): PassageAnswer? {
        val args = LandingPassageRpc.Args(wantedLanguage = language)
        val answer = calls.call(LandingPassageRpc.NAME, args, LandingPassageRpc.Args.serializer(), PassageAnswer.serializer().nullable)
        return if (answer is DataResult.Success) answer.value else null
    }

    /** Trending and completed stories, side by side; [languages] is a comma-separated filter. */
    private suspend fun shelves(languages: String): DataResult<HomeShelves> = coroutineScope {
        val trending = async { stories(StoryListKind.Trending, languages) }
        val completed = async { stories(StoryListKind.Completed, languages) }
        val trendingAnswer = trending.await()
        val completedAnswer = completed.await()
        if (trendingAnswer is DataResult.Failure) return@coroutineScope trendingAnswer
        completedAnswer.map { HomeShelves((trendingAnswer as DataResult.Success).value, it) }
    }

    /** One list of stories; [languages] is a comma-separated filter, or null for every language. */
    private suspend fun stories(kind: StoryListKind, languages: String?): DataResult<StoryShelfContent> {
        // No page size: the database's own is 21, so the shelf keeps the first 20.
        val args = BrowseStoriesRpc.Args(listKind = kind.key, language = languages)
        return calls
            .call(BrowseStoriesRpc.NAME, args, BrowseStoriesRpc.Args.serializer(), StoryListAnswer.serializer())
            .map { shelfOf(StoryListRequest(kind), it) }
    }
}
