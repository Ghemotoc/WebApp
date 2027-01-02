/*
 * Reads and changes the member's Library (APPS-LIB-1).
 * Who calls it: the Library's loaders and models.
 * What it calls next: the functions behind the website's Library: my_library(),
 * my_reading_lists(), reading_list(), browse_stories(), my_follows(), ReadingDaysRepository
 * and the four that change a shelf. They leave out ratings above the reader's age, blocked writers and
 * stories staff hid, so the app adds no rule of its own (CLAUDE.md rule 18).
 */
package tech.ghemotoc.ui.library

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.AgeBandRpc
import tech.ghemotoc.core.database.BrowseStoriesRpc
import tech.ghemotoc.core.database.CreateReadingListRpc
import tech.ghemotoc.core.database.DeleteReadingListRpc
import tech.ghemotoc.core.database.MyFollowsRpc
import tech.ghemotoc.core.database.MyLibraryRpc
import tech.ghemotoc.core.database.MyReadingListsRpc
import tech.ghemotoc.core.database.ReadingListRpc
import tech.ghemotoc.core.database.SetStoryInReadingListRpc
import tech.ghemotoc.core.database.UpdateReadingListRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.StoryListAnswer

/** How many stories the database sends when nobody asks for a number. */
private const val STORIES_IN_A_PAGE = 21

/** The most stories the database sends in one answer. */
private const val MOST_STORIES_AT_ONCE = 60

/** The answer when the shelf was there to change. */
private const val OK = "ok"

/** Which stories browse_stories() lists. */
enum class StoryListSource(val listKind: String) {
    /** One of the lists that fill by themselves; the key is "reading", "saved" or "finished". */
    Library("library"),

    /** A bookshelf; the key is its ID. */
    Shelf("reading_list"),
}

/** The Library's reads and changes. */
class LibraryRepository(private val calls: DatabaseCalls) {
    private val readingDays = ReadingDaysRepository(calls)

    /**
     * The Library tab for the signed-in member.
     *
     * @return the content, or the first problem: a page missing a part without saying so would
     *   look as if the member had lost their shelves.
     */
    suspend fun library(): DataResult<LibraryContent> = coroutineScope {
        // Five answers, side by side.
        val overview = async { overview() }
        val shelves = async { shelves() }
        val follows = async { follows() }
        val habit = async { readingDays.habit() }
        val goal = async { readingDays.goal() }
        overview.await().then { library ->
            shelves.await().then { ownShelves ->
                follows.await().then { followed ->
                    habit.await().map { days ->
                        // Without the goal the Library is still whole, so its problem hides only the goal.
                        val readingGoal = (goal.await() as? DataResult.Success)?.value ?: ReadingGoalAnswer()
                        LibraryContent.Member(library, ownShelves, followed.total, days, readingGoal)
                    }
                }
            }
        }
    }

    /** The sizes of the lists, the stories read lately and the place in each story. */
    suspend fun overview(): DataResult<LibraryAnswer> =
        calls.call(MyLibraryRpc.NAME, null, LibraryAnswer.serializer())

    /** The member's bookshelves, the one changed last first. */
    suspend fun shelves(): DataResult<List<ShelfAnswer>> =
        calls.call(MyReadingListsRpc.NAME, null, ListSerializer(ShelfAnswer.serializer()))

    /** One bookshelf; NotFound when it is gone or private. */
    suspend fun shelf(shelfId: String): DataResult<ShelfAnswer> {
        val args = ReadingListRpc.Args(shelfId)
        return calls
            .call(ReadingListRpc.NAME, args, ReadingListRpc.Args.serializer(), ShelfAnswer.serializer().nullable)
            .then { shelf ->
                if (shelf == null) DataResult.Failure(DataProblem.NotFound) else DataResult.Success(shelf)
            }
    }

    /** What the member follows. */
    suspend fun follows(): DataResult<FollowsAnswer> =
        calls.call(MyFollowsRpc.NAME, null, FollowsAnswer.serializer())

    /**
     * Stories of a list, 21 at a time unless [atLeast] asks for more.
     *
     * @param alreadyShown how many to skip, for the next ones.
     * @param atLeast how many the page showed before it is read again, so a reader far down the
     *   list keeps their place (up to 60, the most in one answer).
     */
    suspend fun stories(
        source: StoryListSource,
        key: String,
        alreadyShown: Int = 0,
        atLeast: Int = 0,
    ): DataResult<StoryListAnswer> {
        val args = BrowseStoriesRpc.Args(
            listKind = source.listKind,
            listKey = key,
            pageOffset = alreadyShown.toDouble().takeIf { alreadyShown > 0 },
            pageSize = atLeast.coerceAtMost(MOST_STORIES_AT_ONCE).toDouble().takeIf { atLeast > STORIES_IN_A_PAGE },
        )
        return calls.call(BrowseStoriesRpc.NAME, args, BrowseStoriesRpc.Args.serializer(), StoryListAnswer.serializer())
    }

    /** True only for a member known to be 18 or over; no answer counts as younger. */
    suspend fun isAdult(): Boolean =
        calls.call(AgeBandRpc.NAME, null, AgeBandRpc.result) == DataResult.Success(AgeBand.V18_PLUS)

    /** Makes a shelf, private until its owner says otherwise. @return why not, or null once made. */
    suspend fun createShelf(name: String): ShelfRefusal? {
        val args = CreateReadingListRpc.Args(name)
        val answer =
            calls.call(
                CreateReadingListRpc.NAME,
                args,
                CreateReadingListRpc.Args.serializer(),
                CreateReadingListRpc.result,
            )
        return (answer as? DataResult.Failure)?.let { ShelfRefusal.fromHint(it.hint) }
    }

    /** Renames a shelf. @return why not, or null once saved. */
    suspend fun renameShelf(shelfId: String, name: String): ShelfRefusal? =
        change(UpdateReadingListRpc.Args(listId = shelfId, newName = name))

    /** Lets anyone with the link see a shelf, or only its owner. @return why not, or null once saved. */
    suspend fun setShelfPublic(shelfId: String, isPublic: Boolean): ShelfRefusal? =
        change(UpdateReadingListRpc.Args(listId = shelfId, makePublic = isPublic))

    /** Sends one change of a shelf's name or audience. */
    private suspend fun change(args: UpdateReadingListRpc.Args): ShelfRefusal? =
        refusalIn(
            calls.call(
                UpdateReadingListRpc.NAME,
                args,
                UpdateReadingListRpc.Args.serializer(),
                ShelfOutcomeAnswer.serializer(),
            ),
        )

    /** Puts a story on a shelf or takes it off. @return why not, or null once saved. */
    suspend fun setOnShelf(shelfId: String, storySlug: String, isOn: Boolean): ShelfRefusal? {
        val args = SetStoryInReadingListRpc.Args(isIn = isOn, listId = shelfId, storySlug = storySlug)
        return refusalIn(
            calls.call(
                SetStoryInReadingListRpc.NAME,
                args,
                SetStoryInReadingListRpc.Args.serializer(),
                ShelfOutcomeAnswer.serializer(),
            ),
        )
    }

    /** Deletes a shelf for good; its stories stay. @return why not, or null once deleted. */
    suspend fun deleteShelf(shelfId: String): ShelfRefusal? {
        val args = DeleteReadingListRpc.Args(shelfId)
        val answer = calls.call(
            DeleteReadingListRpc.NAME,
            args,
            DeleteReadingListRpc.Args.serializer(),
            ShelfOutcomeAnswer.serializer(),
        )
        // A shelf already deleted on another device is what the member asked for.
        return (answer as? DataResult.Failure)?.let { ShelfRefusal.fromHint(it.hint) }
    }

    /** The refusal in [answer], or null when it says "ok". */
    private fun refusalIn(answer: DataResult<ShelfOutcomeAnswer>): ShelfRefusal? =
        when (answer) {
            is DataResult.Failure -> ShelfRefusal.fromHint(answer.hint)
            is DataResult.Success -> if (answer.value.outcome == OK) null else ShelfRefusal.NotSaved
        }
}

/** Goes on with the value of a success; a failure passes through as it is. */
internal inline fun <T, R> DataResult<T>.then(next: (T) -> DataResult<R>): DataResult<R> =
    when (this) {
        is DataResult.Success -> next(value)
        is DataResult.Failure -> this
    }
