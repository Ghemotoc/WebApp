/* The member's own profile and settings (APPS-ME-1). */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.EmailDelivery
import tech.ghemotoc.core.database.LibraryAudience
import tech.ghemotoc.core.database.NotificationKind
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Prepared rows for each table, and the columns asked for. */
private class Rows(private val answers: Map<String, String>) : TableReads {
    val columnsAsked = mutableMapOf<String, String>()

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> {
        columnsAsked[table] = columns
        val text = answers[table] ?: return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), text))
    }
}

private const val LIA = """[{"handle":"lia_writes","pen_name":" ","bio":"Salt.","initials_colour":"sage"}]"""

private const val STORIES =
    """{"handle":"lia_writes","stories":[{"id":"1","slug":"lift","title":"Under the Lift","chapter_count":3}]}"""

class MemberSettingsTest {
    @Test
    fun theProfilePageHasTheWordsTheStoriesAndTheFollowers() = runTest {
        val rows = Rows(mapOf("profiles" to LIA))
        val calls = DatabaseByName(
            mapOf(
                "get_writer_profile" to STORIES,
                "writer_follow_state" to """{"follower_count":148,"following":false}""",
            ),
        )
        val page = assertIs<DataResult.Success<MyProfile>>(MyProfileRepository(calls, rows).page()).value
        assertEquals("lia_writes", page.profile.shownName)
        assertEquals(listOf("Under the Lift"), page.stories.map { it.title })
        assertEquals(148, page.followerCount)
        assertFalse("birth" in rows.columnsAsked.getValue("profiles"), "the date of birth is never asked for")
    }

    @Test
    fun aMissingNumberOfFollowersIsLeftOutAndMissingStoriesAreAProblem() = runTest {
        val rows = Rows(mapOf("profiles" to LIA))
        val withoutFollowers = MyProfileRepository(DatabaseByName(mapOf("get_writer_profile" to STORIES)), rows).page()
        assertNull(assertIs<DataResult.Success<MyProfile>>(withoutFollowers).value.followerCount)
        val withoutStories = MyProfileRepository(DatabaseByName(emptyMap()), rows).page()
        assertEquals(DataProblem.Offline, assertIs<DataResult.Failure>(withoutStories).problem)
    }

    @Test
    fun theDaysBetweenTwoNamesComeFromTheSettingsAndAreThirtyWithoutThem() = runTest {
        val rows = Rows(
            mapOf(
                "settings" to """[{"key":"handle_change_days","value":14},
                    {"key":"open_markets","value":["ro","se"]}]""",
            ),
        )
        val calls = DatabaseByName(emptyMap())
        assertEquals(NameChangeDays(14, 30), MyProfileRepository(calls, rows).nameChangeDays())
        assertEquals(NameChangeDays(30, 30), MyProfileRepository(calls, Rows(emptyMap())).nameChangeDays())
    }

    @Test
    fun aWordTheAppDoesNotKnowIsNeverTakenForSaved() = runTest {
        val calls = DatabaseByName(mapOf("set_my_handle" to "\"some_new_rule\"", "set_my_pen_name" to "\"ok\""))
        val repository = MyProfileRepository(calls, Rows(emptyMap()))
        assertEquals(DataResult.Success(NameOutcome.NotAllowed), repository.setHandle("lia"))
        assertEquals(DataResult.Success(NameOutcome.Ok), repository.setPenName(""))
    }

    @Test
    fun anAnswerWithoutAFieldReadsAsTheMostPrivateChoice() = runTest {
        val repository = MemberSettingsRepository(DatabaseByName(mapOf("my_privacy_settings" to "{}")), UnavailableTableReads)
        val settings = assertIs<DataResult.Success<PrivacySettings>>(repository.privacy()).value
        assertTrue(settings.isUnder18)
        assertEquals(LibraryAudience.ONLY_ME, settings.libraryAudience)
        assertEquals(listOf(PrivacySwitch.ContactDetailsCheck), PrivacySwitch.entries.filter { settings.isOn(it) })
    }

    @Test
    fun eachSwitchIsSavedByItsOwnFunction() = runTest {
        for (switch in PrivacySwitch.entries) {
            assertTrue(PrivacySettings().with(switch, true).isOn(switch), "$switch")
            assertFalse(PrivacySettings().with(switch, false).isOn(switch), "$switch")
        }
        val names = PrivacySwitch.entries.map { switch ->
            val calls = FakeDatabaseCalls("{}")
            assertIs<DataResult.Success<Unit>>(MemberSettingsRepository(calls, UnavailableTableReads).setSwitch(switch, true))
            assertTrue(calls.sentArgs.single()!!.values.single().jsonPrimitive.boolean)
            calls.names.single()
        }
        assertEquals(PrivacySwitch.entries.size, names.toSet().size)
        assertEquals("set_shows_online_status", names.first())
    }

    @Test
    fun anEmailKindFromANewerWebsiteIsSkipped() = runTest {
        val answer = """[{"kind":"new_chapter","delivery":"daily"},{"kind":"from_the_future","delivery":"off"}]"""
        val calls = DatabaseByName(mapOf("my_notification_email_settings" to answer, "set_notification_email" to "{}"))
        val repository = MemberSettingsRepository(calls, UnavailableTableReads)
        val expected = listOf(EmailChoice(NotificationKind.NEW_CHAPTER, EmailDelivery.DAILY))
        assertEquals(DataResult.Success(expected), repository.emails())
        repository.setEmail(NotificationKind.NEW_CHAPTER, EmailDelivery.OFF)
        assertEquals("off", calls.sentArgs["set_notification_email"]!!.getValue("delivery").jsonPrimitive.content)
    }

    /** The Notifications page of a member, whose row says [news] about news emails. */
    private suspend fun emailSettings(isUnder18: Boolean, news: String?): DataResult<EmailSettings> {
        val calls = DatabaseByName(
            mapOf("my_notification_email_settings" to "[]", "my_privacy_settings" to """{"is_under_18":$isUnder18}"""),
        )
        return MemberSettingsRepository(calls, PreparedTables(news?.let { mapOf("profiles" to it) }.orEmpty())).emailSettings()
    }

    @Test
    fun newsEmailsAreOffUntilTheMemberSaysYes() = runTest {
        val no = EmailSettings(emptyList(), wantsNews = false)
        assertEquals(DataResult.Success(no), emailSettings(isUnder18 = false, """[{"marketing_email_opt_in":false}]"""))
        assertEquals(DataResult.Success(no), emailSettings(isUnder18 = false, "[]"))
        val yes = emailSettings(isUnder18 = false, """[{"marketing_email_opt_in":true}]""")
        assertEquals(DataResult.Success(no.copy(wantsNews = true)), yes)
    }

    @Test
    fun newsEmailsAreNotOfferedUnder18() = runTest {
        val answer = emailSettings(isUnder18 = true, """[{"marketing_email_opt_in":true}]""")
        assertNull(assertIs<DataResult.Success<EmailSettings>>(answer).value.wantsNews)
    }

    @Test
    fun aChoiceThatCannotBeReadIsAProblemAndNotANo() = runTest {
        assertEquals(DataResult.Failure(DataProblem.Offline), emailSettings(isUnder18 = false, news = null))
    }

    @Test
    fun theYesToNewsEmailsGoesWhereTheWebsiteKeepsIt() = runTest {
        val calls = DatabaseByName(mapOf("set_marketing_email_opt_in" to "{}"))
        assertEquals(DataResult.Success(Unit), MemberSettingsRepository(calls, UnavailableTableReads).setNewsEmails(true))
        assertEquals("""{"wanted":true}""", calls.sentArgs["set_marketing_email_opt_in"].toString())
    }
}
