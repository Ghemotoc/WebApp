/*
 * Reads what Home shows from the database (APPS-HUB-1).
 * Who calls it: HomeLoader.
 * What it calls next: my_discover_cards(), and StoryListRepository for the lists, behind the
 * website's Home and Discover. They already leave out ratings above the reader's age, blocked
 * writers and stories staff hid, so the app adds no rule of its own (CLAUDE.md rule 18).
 */
package tech.ghemotoc.ui.home

import kotlin.random.Random
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.BecauseYouReadRpc
import tech.ghemotoc.core.database.CloseMemberHintRpc
import tech.ghemotoc.core.database.LandingPassageRpc
import tech.ghemotoc.core.database.MyDiscoverCardsRpc
import tech.ghemotoc.core.database.MyMemberHintsRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.EVERY_LANGUAGE
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryShelfContent

/**
 * Reads Home's lists.
 *
 * @param readNotice what the box at the top says; see noticeOnHome().
 * @param mix decides the order of the Completed shelf. One Home keeps one mix, so the covers don't
 *   change places when the page is read again; tests pass their own.
 */
class HomeRepository(
    private val calls: DatabaseCalls,
    private val mix: Int = Random.nextInt(),
    private val readNotice: suspend () -> HomeNotice? = { null },
) {
    /**
     * Home for the signed-in member.
     *
     * @param interfaceLanguage the app's language.
     * @return the content, or the first problem: a page missing a part without saying so would
     *   look as if the member had stopped reading or followed nobody.
     */
    suspend fun memberHome(interfaceLanguage: String): DataResult<HomeContent> = coroutineScope {
        // Step 1: the Continue reading card, the followed writers' stories and the tips, side by side.
        val cards = async { calls.call(MyDiscoverCardsRpc.NAME, null, DiscoverCardsAnswer.serializer()) }
        val followed = async { followed(interfaceLanguage) }
        val tips = async { hasTips() }
        val notice = async { readNotice() }
        val suggested = async { becauseYouRead() }
        val cardsAnswer = cards.await()
        val followedAnswer = followed.await()
        if (cardsAnswer is DataResult.Failure) return@coroutineScope cardsAnswer
        if (followedAnswer is DataResult.Failure) return@coroutineScope followedAnswer
        val continueReading = (cardsAnswer as DataResult.Success).value.continueReading
        val newChapters = (followedAnswer as DataResult.Success).value.stories

        // Step 2: the two shelves only when no followed writer has anything to read.
        if (newChapters.isNotEmpty()) {
            return@coroutineScope DataResult.Success(HomeContent.Member(continueReading, newChapters, shelves = null, tips.await(), notice.await(), suggested.await()))
        }
        shelves(interfaceLanguage, isMember = true)
            .map { shelves -> HomeContent.Member(continueReading, emptyList(), shelves, tips.await(), notice.await(), suggested.await()) }
    }

    /** The row from a finished story; suggestions are extra, so a problem means none. */
    private suspend fun becauseYouRead(): BecauseYouRead? {
        val answer = calls.call(BecauseYouReadRpc.NAME, null, BecauseYouReadAnswer.serializer())
        return (answer as? DataResult.Success)?.value?.asRow()
    }

    /** Only the box at the top, asked for again once the member did what it said. */
    suspend fun notice(): HomeNotice? = readNotice()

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

    /** Home for someone who isn't signed in: a passage and two shelves in the app's language. */
    suspend fun visitorHome(interfaceLanguage: String): DataResult<HomeContent> = coroutineScope {
        val passage = async { passage(interfaceLanguage) }
        shelves(interfaceLanguage, isMember = false).map { shelves -> HomeContent.Visitor(passage.await(), shelves) }
    }

    /** A passage from a classic; null when none fits or it can't be read, and Home goes without it. */
    private suspend fun passage(language: String): PassageAnswer? {
        val args = LandingPassageRpc.Args(wantedLanguage = language)
        val answer = calls.call(LandingPassageRpc.NAME, args, LandingPassageRpc.Args.serializer(), PassageAnswer.serializer().nullable)
        return if (answer is DataResult.Success) answer.value else null
    }

    /** Trending and completed stories, side by side; a shelf with too few fills up with other languages. */
    private suspend fun shelves(interfaceLanguage: String, isMember: Boolean): DataResult<HomeShelves> = coroutineScope {
        val lists = StoryListRepository(calls, interfaceLanguage)
        val trending = async { lists.shelf(StoryListRequest(StoryListKind.Trending), isMember) }
        val completed = async { lists.shelf(StoryListRequest(StoryListKind.Completed), isMember) }
        val trendingAnswer = trending.await()
        val completedAnswer = completed.await()
        if (trendingAnswer is DataResult.Failure) return@coroutineScope trendingAnswer
        completedAnswer.map { HomeShelves((trendingAnswer as DataResult.Success).value, inANewMix(it)) }
    }

    /**
     * The Completed shelf in a mix of its own, as on the website's home page (isShuffled in
     * DiscoverShelf.tsx; Robert's decision card, 12 Dec 2026), so it doesn't repeat Trending cover by
     * cover (S1-E16-56). A shelf filled up with other languages keeps the reader's own in front.
     */
    private fun inANewMix(completed: StoryShelfContent): StoryShelfContent {
        if (completed.request.language == EVERY_LANGUAGE) return completed
        return completed.copy(stories = completed.stories.shuffled(Random(mix)))
    }

    /** The newest chapters of followed writers, in every language. */
    private suspend fun followed(interfaceLanguage: String): DataResult<StoryShelfContent> =
        StoryListRepository(calls, interfaceLanguage).shelf(StoryListRequest(StoryListKind.Following), isMember = true)
}
