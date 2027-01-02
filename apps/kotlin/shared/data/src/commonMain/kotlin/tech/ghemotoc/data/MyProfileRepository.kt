/*
 * The signed-in member's own profile: reading it and changing it (APPS-ME-1; stories S1-E2-04 and
 * S1-E5-05 on the website, src/features/people/api/).
 * Who calls it: the Profile tab, Settings and Edit profile.
 * What it calls next: the member's own profiles row, get_writer_profile(), writer_follow_state(),
 * and the set_my_…() functions, which hold every rule about names.
 *
 * The row is read by its columns, never whole: it also holds the date of birth, which these
 * screens never show, so they never ask for it.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.GetWriterProfileRpc
import tech.ghemotoc.core.database.MyFollowersRpc
import tech.ghemotoc.core.database.SetMyBioRpc
import tech.ghemotoc.core.database.SetMyHandleRpc
import tech.ghemotoc.core.database.SetMyHeadlineAndWebsiteRpc
import tech.ghemotoc.core.database.SetMyPenNameRpc
import tech.ghemotoc.core.database.WriterFollowStateRpc

/** The columns of the member's own row that the app asks for. */
private const val OWN_COLUMNS = "handle,pen_name,bio,headline,website_url,initials_colour"

/** The settings that say how often a name may change, and the days when they can't be read. */
private const val HANDLE_DAYS = "handle_change_days"
private const val PEN_NAME_DAYS = "pen_name_change_days"
private const val USUAL_DAYS = 30

/** The longest headline and bio the database takes. */
const val LONGEST_HEADLINE: Int = 80
const val LONGEST_BIO: Int = 300

/**
 * What the member wrote about themselves.
 *
 * @property handle null only for a Google or Apple account that hasn't picked a username yet.
 * @property initialsColour the circle behind the initials: "plum", "gold" and five more.
 */
@Serializable
data class OwnProfile(
    val handle: String? = null,
    @SerialName("pen_name") val penName: String? = null,
    val bio: String? = null,
    val headline: String? = null,
    @SerialName("website_url") val websiteUrl: String? = null,
    @SerialName("initials_colour") val initialsColour: String? = null,
) {
    /** The name on stories: the pen name, else the username. */
    val shownName: String get() = penName?.takeIf { it.isNotBlank() } ?: handle.orEmpty()
}

/** A published story on a profile. */
@Serializable
data class ProfileStory(
    val slug: String,
    val title: String,
    @SerialName("category_slug") val categorySlug: String? = null,
    @SerialName("completion_status") val completionStatus: String? = null,
    @SerialName("chapter_count") val chapterCount: Int = 0,
)

/** The part of get_writer_profile() the member's own page needs. */
@Serializable
internal data class PublicProfileAnswer(val stories: List<ProfileStory> = emptyList())

/** Who follows a writer, as a number. */
@Serializable
internal data class FollowCountAnswer(@SerialName("follower_count") val followerCount: Int = 0)

/**
 * The Profile tab.
 *
 * @property followerCount null when it couldn't be read; the page then leaves the number out.
 */
data class MyProfile(
    val profile: OwnProfile,
    val stories: List<ProfileStory> = emptyList(),
    val followerCount: Int? = null,
)

/** How many days pass between two changes of a name. */
data class NameChangeDays(val handle: Int = USUAL_DAYS, val penName: Int = USUAL_DAYS)

/** What the database says about a new username or pen name; [word] is its answer. */
enum class NameOutcome(val word: String) {
    Ok("ok"),
    TooShort("too_short"),
    TooLong("too_long"),
    InvisibleCharacters("invisible_characters"),
    Spaces("spaces"),
    LooksOfficial("looks_like_staff"),
    Reserved("reserved"),
    NotAllowed("not_allowed"),
    Taken("taken"),
    TooSoon("too_soon"),
    ;

    companion object {
        /** The outcome for a word; a word this app doesn't know yet still means "not saved". */
        fun of(word: String): NameOutcome = entries.firstOrNull { it.word == word } ?: NotAllowed
    }
}

/** One row of the settings table; other settings hold lists and objects, so any JSON is read. */
@Serializable
private data class SettingValueRow(val key: String, val value: JsonElement? = null)

/** Reads and changes the member's own profile. */
class MyProfileRepository(private val calls: DatabaseCalls, private val tables: TableReads) {
    /**
     * The member's own followers, the newest first. The database answers only the caller's list
     * (Q50: nobody sees who follows another writer).
     */
    suspend fun followers(): DataResult<List<MyFollowersRpc.Row>> =
        calls.call(MyFollowersRpc.NAME, JsonObject(emptyMap()), MyFollowersRpc.result)

    /** The member's own words and names. */
    suspend fun own(): DataResult<OwnProfile> =
        when (val rows = tables.rows("profiles", OWN_COLUMNS, OwnProfile.serializer())) {
            is DataResult.Failure -> rows
            is DataResult.Success ->
                rows.value.firstOrNull()?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
        }

    /**
     * The Profile tab: the member's words, stories and number of followers.
     * @return the page, or the problem that kept the words or the stories away. A page without
     *   its stories would look as if they were gone, so that is a problem too.
     */
    suspend fun page(): DataResult<MyProfile> {
        // Step 1: the username, which the two other questions need.
        val profile = when (val answer = own()) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value
        }
        val handle = profile.handle ?: return DataResult.Success(MyProfile(profile))
        // Step 2: the stories and the followers, side by side.
        return coroutineScope {
            val stories = async { storiesOf(handle) }
            val followers = async { followersOf(handle) }
            stories.await().map { MyProfile(profile, it, followers.await()) }
        }
    }

    /** What the profile page of [handle] lists. */
    private suspend fun storiesOf(handle: String): DataResult<List<ProfileStory>> =
        calls.call(
            GetWriterProfileRpc.NAME,
            GetWriterProfileRpc.Args(handle),
            GetWriterProfileRpc.Args.serializer(),
            PublicProfileAnswer.serializer().nullable,
        ).map { it?.stories.orEmpty() }

    /** The number of followers, or null when it couldn't be read. */
    private suspend fun followersOf(handle: String): Int? {
        val answer = calls.call(
            WriterFollowStateRpc.NAME,
            WriterFollowStateRpc.Args(handle),
            WriterFollowStateRpc.Args.serializer(),
            FollowCountAnswer.serializer().nullable,
        )
        return (answer as? DataResult.Success)?.value?.followerCount
    }

    /** How often names may change; the usual 30 days when it can't be read. */
    suspend fun nameChangeDays(): NameChangeDays {
        val rows = tables.rows("settings", "key,value", SettingValueRow.serializer())
        val values = (rows as? DataResult.Success)?.value.orEmpty()
            .associate { it.key to (it.value as? JsonPrimitive)?.content }
        return NameChangeDays(
            handle = values[HANDLE_DAYS]?.toIntOrNull() ?: USUAL_DAYS,
            penName = values[PEN_NAME_DAYS]?.toIntOrNull() ?: USUAL_DAYS,
        )
    }

    /** Changes the username. */
    suspend fun setHandle(handle: String): DataResult<NameOutcome> =
        calls.call(
            SetMyHandleRpc.NAME,
            SetMyHandleRpc.Args(handle),
            SetMyHandleRpc.Args.serializer(),
            SetMyHandleRpc.result,
        ).map(NameOutcome::of)

    /** Changes the pen name; empty means the username shows. */
    suspend fun setPenName(penName: String): DataResult<NameOutcome> =
        calls.call(
            SetMyPenNameRpc.NAME,
            SetMyPenNameRpc.Args(penName),
            SetMyPenNameRpc.Args.serializer(),
            SetMyPenNameRpc.result,
        ).map(NameOutcome::of)

    /** Changes the bio; NotAllowed for an account that can only read. */
    suspend fun setBio(bio: String): DataResult<Unit> =
        calls.call(SetMyBioRpc.NAME, SetMyBioRpc.Args(bio), SetMyBioRpc.Args.serializer(), SetMyBioRpc.result)
            .map { }

    /**
     * Changes the headline and the website together, as the database does. Refused means the
     * website: the caller checks the headline's length first ([LONGEST_HEADLINE]).
     */
    suspend fun setHeadlineAndWebsite(headline: String, website: String): DataResult<Unit> =
        calls.call(
            SetMyHeadlineAndWebsiteRpc.NAME,
            SetMyHeadlineAndWebsiteRpc.Args(newHeadline = headline, newWebsite = website),
            SetMyHeadlineAndWebsiteRpc.Args.serializer(),
            SetMyHeadlineAndWebsiteRpc.result,
        ).map { }
}
