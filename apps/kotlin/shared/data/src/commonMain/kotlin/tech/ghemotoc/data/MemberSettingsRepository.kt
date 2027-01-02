/*
 * The member's privacy, message and email settings (APPS-ME-1; stories S1-E13-01, S1-E9-04 and
 * S1-E7-02 on the website).
 * Who calls it: Settings › Privacy, Messages, Notifications and Blocked accounts.
 * What it calls next: my_…() to read and set_…() to change. The database holds the rules, so a
 * member under 18 can't loosen from a phone what the website wouldn't let them loosen.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationStrategy
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.database.EmailDelivery
import tech.ghemotoc.core.database.LibraryAudience
import tech.ghemotoc.core.database.MessageAudience
import tech.ghemotoc.core.database.MyBlockedAccountsRpc
import tech.ghemotoc.core.database.MyMessageSettingsRpc
import tech.ghemotoc.core.database.MyNotificationEmailSettingsRpc
import tech.ghemotoc.core.database.MyPrivacySettingsRpc
import tech.ghemotoc.core.database.NotificationKind
import tech.ghemotoc.core.database.ProfileAudience
import tech.ghemotoc.core.database.SetAdultsMayMessageRpc
import tech.ghemotoc.core.database.SetChecksPersonalDetailsRpc
import tech.ghemotoc.core.database.SetLibraryAudienceRpc
import tech.ghemotoc.core.database.SetMarketingEmailOptInRpc
import tech.ghemotoc.core.database.SetMessageAudienceRpc
import tech.ghemotoc.core.database.SetMessageEmailsRpc
import tech.ghemotoc.core.database.SetMyLocaleRpc
import tech.ghemotoc.core.database.SetNotificationEmailRpc
import tech.ghemotoc.core.database.SetProfileAudienceRpc
import tech.ghemotoc.core.database.SetShowsInWritingNowRpc
import tech.ghemotoc.core.database.SetShowsOnlineStatusRpc
import tech.ghemotoc.core.database.SetShowsReaderLevelRpc
import tech.ghemotoc.core.database.SetShowsStoriesInSearchRpc
import tech.ghemotoc.core.database.SetSuggestMeRpc
import tech.ghemotoc.core.database.SetSuggestsFromReadingRpc

/**
 * What others see of the member. Each default is the most private choice, so an answer with a
 * field missing never shows more than the member allowed.
 *
 * @property parentSpotlight under 16, a parent's yes to being suggested: "not_needed", "agreed",
 *   "asked" or "none".
 * @property canShowStoriesInSearch true from 16, when the choice is offered at all.
 */
@Serializable
data class PrivacySettings(
    @SerialName("profile_audience") val profileAudience: ProfileAudience = ProfileAudience.PEOPLE_I_FOLLOW,
    @SerialName("library_audience") val libraryAudience: LibraryAudience = LibraryAudience.ONLY_ME,
    @SerialName("shows_online_status") val showsOnlineStatus: Boolean = false,
    @SerialName("is_under_18") val isUnder18: Boolean = true,
    @SerialName("suggest_me") val suggestMe: Boolean = false,
    @SerialName("parent_spotlight") val parentSpotlight: String = "none",
    @SerialName("shows_reader_level") val showsReaderLevel: Boolean = false,
    @SerialName("checks_personal_details") val checksPersonalDetails: Boolean = true,
    @SerialName("suggests_from_reading") val suggestsFromReading: Boolean = false,
    @SerialName("shows_in_writing_now") val showsInWritingNow: Boolean = false,
    @SerialName("can_show_stories_in_search") val canShowStoriesInSearch: Boolean = false,
    @SerialName("shows_stories_in_search") val showsStoriesInSearch: Boolean = false,
)

/** The privacy switches, each with the function that saves it. */
enum class PrivacySwitch {
    OnlineStatus,
    SuggestMe,
    SuggestionsFromReading,
    ReaderLevel,
    WritingNow,
    StoriesInSearch,
    ContactDetailsCheck,
}

/** Whether [switch] is on. */
fun PrivacySettings.isOn(switch: PrivacySwitch): Boolean = when (switch) {
    PrivacySwitch.OnlineStatus -> showsOnlineStatus
    PrivacySwitch.SuggestMe -> suggestMe
    PrivacySwitch.SuggestionsFromReading -> suggestsFromReading
    PrivacySwitch.ReaderLevel -> showsReaderLevel
    PrivacySwitch.WritingNow -> showsInWritingNow
    PrivacySwitch.StoriesInSearch -> showsStoriesInSearch
    PrivacySwitch.ContactDetailsCheck -> checksPersonalDetails
}

/** The settings with [switch] turned on or off. */
fun PrivacySettings.with(switch: PrivacySwitch, isOn: Boolean): PrivacySettings = when (switch) {
    PrivacySwitch.OnlineStatus -> copy(showsOnlineStatus = isOn)
    PrivacySwitch.SuggestMe -> copy(suggestMe = isOn)
    PrivacySwitch.SuggestionsFromReading -> copy(suggestsFromReading = isOn)
    PrivacySwitch.ReaderLevel -> copy(showsReaderLevel = isOn)
    PrivacySwitch.WritingNow -> copy(showsInWritingNow = isOn)
    PrivacySwitch.StoriesInSearch -> copy(showsStoriesInSearch = isOn)
    PrivacySwitch.ContactDetailsCheck -> copy(checksPersonalDetails = isOn)
}

/** The three age groups messages work by. */
@Serializable
enum class MessageAgeGroup {
    /** 18 and over. */
    @SerialName("adult") Adult,

    /** 16 and 17. */
    @SerialName("teen") Teen,

    /** Under 16: adults can never write to them. */
    @SerialName("child") Child,
}

/** Who may start a chat with the member, and the emails about it; the defaults are the most private choices. */
@Serializable
data class MessageSettings(
    val audience: MessageAudience = MessageAudience.NOBODY,
    @SerialName("age_group") val ageGroup: MessageAgeGroup = MessageAgeGroup.Child,
    @SerialName("adults_may_message") val adultsMayMessage: Boolean = false,
    @SerialName("email") val emails: MessageEmails = MessageEmails(),
)

/** How one kind of notification reaches the member's email. */
data class EmailChoice(val kind: NotificationKind, val delivery: EmailDelivery)

/**
 * Settings › Notifications.
 *
 * @property wantsNews the member's own yes to news emails, or null under 18, when it isn't offered.
 */
data class EmailSettings(val choices: List<EmailChoice>, val wantsNews: Boolean? = null)

/** The one column of the member's own row that holds the yes to news emails. */
private const val NEWS_COLUMN = "marketing_email_opt_in"

@Serializable
private data class NewsEmailsRow(@SerialName(NEWS_COLUMN) val isWanted: Boolean = false)

/** The answer's own words, so a kind added later is skipped instead of emptying the page. */
@Serializable
private data class EmailChoiceAnswer(val kind: String, val delivery: String) {
    fun toChoice(): EmailChoice? {
        val knownKind = NotificationKind.entries.firstOrNull { it.name.lowercase() == kind }
        val knownDelivery = EmailDelivery.entries.firstOrNull { it.name.lowercase() == delivery }
        return if (knownKind == null || knownDelivery == null) null else EmailChoice(knownKind, knownDelivery)
    }
}

/** An account the member blocked. */
data class BlockedAccount(val handle: String, val displayName: String)

/** Reads and saves the settings; each change is saved by itself, at once. */
class MemberSettingsRepository(private val calls: DatabaseCalls, private val tables: TableReads) {
    /** What others see. */
    suspend fun privacy(): DataResult<PrivacySettings> =
        calls.call(MyPrivacySettingsRpc.NAME, null, PrivacySettings.serializer())

    /** Who can see the profile. */
    suspend fun setProfileAudience(audience: ProfileAudience): DataResult<Unit> =
        send(SetProfileAudienceRpc.NAME, SetProfileAudienceRpc.Args(audience), SetProfileAudienceRpc.Args.serializer())

    /** Who can see the library; the database refuses "everyone" under 18. */
    suspend fun setLibraryAudience(audience: LibraryAudience): DataResult<Unit> =
        send(SetLibraryAudienceRpc.NAME, SetLibraryAudienceRpc.Args(audience), SetLibraryAudienceRpc.Args.serializer())

    /** Saves one switch. */
    suspend fun setSwitch(switch: PrivacySwitch, isOn: Boolean): DataResult<Unit> = when (switch) {
        PrivacySwitch.OnlineStatus -> send(
            SetShowsOnlineStatusRpc.NAME, SetShowsOnlineStatusRpc.Args(isOn), SetShowsOnlineStatusRpc.Args.serializer(),
        )
        PrivacySwitch.SuggestMe ->
            send(SetSuggestMeRpc.NAME, SetSuggestMeRpc.Args(isOn), SetSuggestMeRpc.Args.serializer())
        PrivacySwitch.SuggestionsFromReading -> send(
            SetSuggestsFromReadingRpc.NAME,
            SetSuggestsFromReadingRpc.Args(isOn),
            SetSuggestsFromReadingRpc.Args.serializer(),
        )
        PrivacySwitch.ReaderLevel -> send(
            SetShowsReaderLevelRpc.NAME, SetShowsReaderLevelRpc.Args(isOn), SetShowsReaderLevelRpc.Args.serializer(),
        )
        PrivacySwitch.WritingNow -> send(
            SetShowsInWritingNowRpc.NAME, SetShowsInWritingNowRpc.Args(isOn), SetShowsInWritingNowRpc.Args.serializer(),
        )
        PrivacySwitch.StoriesInSearch -> send(
            SetShowsStoriesInSearchRpc.NAME,
            SetShowsStoriesInSearchRpc.Args(isOn),
            SetShowsStoriesInSearchRpc.Args.serializer(),
        )
        PrivacySwitch.ContactDetailsCheck -> send(
            SetChecksPersonalDetailsRpc.NAME,
            SetChecksPersonalDetailsRpc.Args(isOn),
            SetChecksPersonalDetailsRpc.Args.serializer(),
        )
    }

    /** Who may start a chat. */
    suspend fun messages(): DataResult<MessageSettings> =
        calls.call(MyMessageSettingsRpc.NAME, null, MessageSettings.serializer())

    /** Changes who may start a chat. */
    suspend fun setMessageAudience(audience: MessageAudience): DataResult<Unit> =
        send(SetMessageAudienceRpc.NAME, SetMessageAudienceRpc.Args(audience), SetMessageAudienceRpc.Args.serializer())

    /** At 16 and 17, lets adults write or stops them; the database refuses it at any other age. */
    suspend fun setAdultsMayMessage(isAllowed: Boolean): DataResult<Unit> = send(
        SetAdultsMayMessageRpc.NAME, SetAdultsMayMessageRpc.Args(isAllowed), SetAdultsMayMessageRpc.Args.serializer(),
    )

    /** Saves the emails about messages; under 18 the database refuses quiet hours that end early. */
    suspend fun setMessageEmails(emails: MessageEmails): DataResult<Unit> = calls.call(
        SetMessageEmailsRpc.NAME,
        SetMessageEmailsRpc.Args(emails.areOn, emails.quietFrom, emails.showsHours, emails.quietUntil),
        SetMessageEmailsRpc.Args.serializer(),
        SetMessageEmailsRpc.result,
    ).map { }

    /**
     * The whole Notifications page. News emails are offered from 18 only (Q50): the database refuses
     * them to anyone younger, so the page doesn't ask.
     */
    suspend fun emailSettings(): DataResult<EmailSettings> = coroutineScope {
        // Step 1: the kinds and the age group, side by side.
        val kinds = async { emails() }
        val isUnder18 = when (val answer = privacy()) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value.isUnder18
        }
        val choices = when (val answer = kinds.await()) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value
        }
        // Step 2: an adult's own yes to news. Nobody has said yes until they do.
        if (isUnder18) return@coroutineScope DataResult.Success(EmailSettings(choices))
        tables.rows("profiles", NEWS_COLUMN, NewsEmailsRow.serializer()).map { rows ->
            EmailSettings(choices, wantsNews = rows.firstOrNull()?.isWanted == true)
        }
    }

    /** Saves the yes or no to news emails, in the same place as the website; refused under 18. */
    suspend fun setNewsEmails(isWanted: Boolean): DataResult<Unit> = send(
        SetMarketingEmailOptInRpc.NAME, SetMarketingEmailOptInRpc.Args(isWanted), SetMarketingEmailOptInRpc.Args.serializer(),
    )

    /** How each kind of notification reaches the email. */
    internal suspend fun emails(): DataResult<List<EmailChoice>> =
        calls.call(MyNotificationEmailSettingsRpc.NAME, null, ListSerializer(EmailChoiceAnswer.serializer()))
            .map { rows -> rows.mapNotNull { it.toChoice() } }

    /** Changes one kind. */
    suspend fun setEmail(kind: NotificationKind, delivery: EmailDelivery): DataResult<Unit> = send(
        SetNotificationEmailRpc.NAME,
        SetNotificationEmailRpc.Args(delivery = delivery, kind = kind),
        SetNotificationEmailRpc.Args.serializer(),
    )

    /** The accounts the member blocked, newest first. */
    suspend fun blockedAccounts(): DataResult<List<BlockedAccount>> =
        calls.call(MyBlockedAccountsRpc.NAME, null, MyBlockedAccountsRpc.result).map { rows ->
            rows.mapNotNull { row ->
                row.handle?.let { handle -> BlockedAccount(handle, row.displayName ?: handle) }
            }
        }

    /** The language of the emails and notifications, such as "sv". */
    suspend fun setInterfaceLanguage(language: String): DataResult<Unit> =
        calls.call(SetMyLocaleRpc.NAME, SetMyLocaleRpc.Args(language), SetMyLocaleRpc.Args.serializer(), SetMyLocaleRpc.result).map { }

    /** Calls a function that only saves. */
    private suspend fun <A> send(
        name: String,
        args: A,
        serializer: SerializationStrategy<A>,
    ): DataResult<Unit> = calls.call(name, args, serializer, Unit.serializer())
}
