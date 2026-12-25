package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

private const val EMAIL = "lia.writes@example.com"

private val answers = JoinAnswers(
    handle = "lia_writes ",
    birthDate = CalendarDay(2010, 3, 9),
    termsVersionId = "terms-id",
    privacyVersionId = "privacy-id",
    locale = "ro",
)

private val fromFlorida = ConnectionSource {
    SignUpConnection("US", "signed country", "FL", regionToken = "signed state", ipToken = "signed connection")
}

/** A joining repository where throwaway addresses are [isAllowed] and [auth] answers the rest. */
private fun joining(
    auth: AuthCalls,
    isAllowed: Boolean = true,
    leakedHashes: LeakedHashSource = LeakedHashSource { null },
) = SignUpRepository(
    auth,
    DatabaseByName(mapOf("email_domain_allowed" to "$isAllowed")),
    fromFlorida,
    leakedHashes,
)

class SignUpRepositoryTest {
    @Test
    fun joiningSendsTheAnswersUnderTheNamesTheDatabaseReads() = runTest {
        val auth = FakeAuthCalls()
        assertEquals(JoinResult.EmailSent, joining(auth).withPassword(EMAIL, "a password", answers))
        val expected = mapOf(
            "birth_date" to "2010-03-09",
            "accepted_terms_version_id" to "terms-id",
            "accepted_privacy_version_id" to "privacy-id",
            "locale" to "ro",
            "handle" to "lia_writes",
            "signup_context" to "signed country",
            "signup_region" to "signed state",
            "signup_ip" to "signed connection",
        )
        assertEquals(expected.mapValues { (_, value) -> JsonPrimitive(value) }, auth.signUpData?.toMap())
    }

    @Test
    fun aLeakedPasswordIsRefusedBeforeAnyAccountIsMade() = runTest {
        val auth = FakeAuthCalls()
        val leaked = LeakedHashSource { "$REST_OF_PASSWORD_HASH:9545824" }
        val result = joining(auth, leakedHashes = leaked).withPassword(EMAIL, "password", answers)
        assertEquals(JoinResult.LeakedPassword, result)
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun joiningWithoutAPasswordEmailsACode() = runTest {
        val auth = FakeAuthCalls()
        assertEquals(JoinResult.EmailSent, joining(auth).withCode(EMAIL, answers))
        assertEquals(listOf("send code $EMAIL"), auth.made)
    }

    @Test
    fun aThrowawayAddressIsToldSoBeforeAnyAccountIsMade() = runTest {
        val auth = FakeAuthCalls()
        assertEquals(JoinResult.ThrowawayEmail, joining(auth, isAllowed = false).withPassword(EMAIL, "x", answers))
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun refusalsHaveTheirOwnResult() = runTest {
        val expected = mapOf(
            "weak_password" to JoinResult.WeakPassword,
            "over_email_send_rate_limit" to JoinResult.TooManyTries,
            "unexpected_failure" to JoinResult.RefusedBy(JoinRule.Unnamed),
        )
        expected.forEach { (code, result) ->
            val auth = FakeAuthCalls(AuthAnswer.Refused(code, DataProblem.ServerError))
            assertEquals(result, joining(auth).withPassword(EMAIL, "x", answers), code)
        }
    }

    @Test
    fun aGoogleOrAppleAccountJoinsOrHearsWhichRuleSaidNo() = runTest {
        val expected = mapOf(
            """{"outcome":"ok"}""" to JoinResult.Joined,
            """{"outcome":"finished"}""" to JoinResult.Joined,
            """{"outcome":"refused","rule":"age"}""" to JoinResult.RefusedBy(JoinRule.Age),
            """{"outcome":"refused","rule":"username"}""" to JoinResult.RefusedBy(JoinRule.Username),
            """{"outcome":"refused","rule":"new_rule"}""" to JoinResult.RefusedBy(JoinRule.Unnamed),
        )
        expected.forEach { (answer, result) ->
            val calls = DatabaseByName(mapOf("finish_social_sign_up" to answer))
            val joining = SignUpRepository(FakeAuthCalls(), calls, fromFlorida) { null }
            assertEquals(result, joining.finishWithCompany(answers), answer)
        }
    }

    @Test
    fun decidingNotToJoinSignsTheAccountOut() = runTest {
        val auth = FakeAuthCalls()
        val calls = DatabaseByName(mapOf("cancel_social_sign_up" to ""))
        assertEquals(DataResult.Success(Unit), SignUpRepository(auth, calls, fromFlorida) { null }.cancelWithCompany())
        assertEquals(listOf("sign out"), auth.made)
    }

    @Test
    fun aUsernameIsCheckedByTheDatabase() = runTest {
        val calls = DatabaseByName(mapOf("check_handle" to "\"taken\""))
        val repository = SignUpRepository(FakeAuthCalls(), calls, { SignUpConnection() }, { null })
        assertEquals(DataResult.Success(UsernameAnswer.Taken), repository.checkUsername(" lia "))
        assertEquals("lia", calls.sentArgs.getValue("check_handle")!!.getValue("candidate").jsonPrimitive.content)

        val newerDatabase = DatabaseByName(mapOf("check_handle" to "\"new_word\""))
        val newer = SignUpRepository(FakeAuthCalls(), newerDatabase, { SignUpConnection() }, { null })
        assertEquals(DataResult.Failure(DataProblem.Unknown), newer.checkUsername("lia"))
    }
}
