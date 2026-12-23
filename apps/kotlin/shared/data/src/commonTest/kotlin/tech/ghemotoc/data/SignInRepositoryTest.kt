package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlin.time.Instant

private const val EMAIL = "lia.writes@example.com"
private const val PAUSE_END = "2026-12-22T22:30:00+00:00"

/** A database where nothing is paused and the account is a member, with [changes] on top. */
private fun database(vararg changes: Pair<String, String>) = DatabaseByName(
    mapOf(
        "sign_in_pause_until" to "null",
        "record_sign_in_failure" to "null",
        "clear_my_sign_in_failures" to "",
        "my_app_access" to "\"member\"",
    ) + changes,
)

/** A refusal with Supabase Auth's [code]. */
private fun refused(code: String) = FakeAuthCalls(AuthAnswer.Refused(code, DataProblem.Refused))

class SignInRepositoryTest {
    @Test
    fun aMemberSignsInAndTheirWrongTriesAreForgotten() = runTest {
        val auth = FakeAuthCalls()
        val calls = database()
        assertEquals(SignInResult.SignedIn, SignInRepository(auth, calls).withPassword(" $EMAIL ", "a password"))
        assertEquals(listOf("password $EMAIL"), auth.made)
        assertEquals(listOf("sign_in_pause_until", "clear_my_sign_in_failures", "my_app_access"), calls.names)
    }

    @Test
    fun aRunningPauseStopsTheTryBeforeItIsMade() = runTest {
        val auth = FakeAuthCalls()
        val calls = database("sign_in_pause_until" to "\"$PAUSE_END\"")
        val result = SignInRepository(auth, calls).withPassword(EMAIL, "x")
        assertEquals(SignInResult.Paused(Instant.parse(PAUSE_END)), result)
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun aWrongPasswordIsCountedAndTooManyStartAPause() = runTest {
        val first = SignInRepository(refused("invalid_credentials"), database())
        assertEquals(SignInResult.WrongDetails, first.withPassword(EMAIL, "x"))
        val last = SignInRepository(
            refused("invalid_credentials"),
            database("record_sign_in_failure" to "\"$PAUSE_END\""),
        )
        assertEquals(SignInResult.Paused(Instant.parse(PAUSE_END)), last.withPassword(EMAIL, "x"))
    }

    @Test
    fun anExpiredCodeIsNotCountedAsAWrongTry() = runTest {
        val calls = database()
        val result = SignInRepository(refused("otp_expired"), calls).withCode(EMAIL, "123456", isCodeExpired = true)
        assertEquals(SignInResult.ExpiredCode, result)
        assertFalse("record_sign_in_failure" in calls.names)
    }

    @Test
    fun aWrongCodeStillInItsHourIsCounted() = runTest {
        val calls = database()
        val result = SignInRepository(refused("otp_expired"), calls).withCode(EMAIL, "123456", isCodeExpired = false)
        assertEquals(SignInResult.WrongDetails, result)
        assertTrue("record_sign_in_failure" in calls.names)
    }

    @Test
    fun otherRefusalsHaveTheirOwnResult() = runTest {
        val expected = mapOf(
            "email_not_confirmed" to SignInResult.EmailNotConfirmed,
            "user_banned" to SignInResult.Banned,
            "over_request_rate_limit" to SignInResult.TooManyTries,
            "something_new" to SignInResult.Failed(DataProblem.Refused),
        )
        expected.forEach { (code, result) ->
            assertEquals(result, SignInRepository(refused(code), database()).withPassword(EMAIL, "x"), code)
        }
    }

    @Test
    fun anAccountForTheWebsiteOnlyIsSignedOutAgain() = runTest {
        val auth = FakeAuthCalls()
        val calls = database("my_app_access" to "\"website_only\"")
        val result = SignInRepository(auth, calls).withCompanyReturn("$COMPANY_RETURN_ADDRESS?code=abc")
        assertEquals(SignInResult.WebsiteOnly, result)
        assertEquals(listOf("company code abc", "sign out"), auth.made)
    }

    @Test
    fun aNewGoogleOrAppleAccountGoesOnToJoin() = runTest {
        val auth = FakeAuthCalls()
        val calls = database("my_app_access" to "\"not_joined\"")
        val result = SignInRepository(auth, calls).withCompanyReturn("$COMPANY_RETURN_ADDRESS?code=abc")
        assertEquals(SignInResult.NeedsToJoin, result)
        assertFalse("sign out" in auth.made)
    }

    @Test
    fun aSignInWithoutAClearAnswerAboutAccessIsUndone() = runTest {
        val auth = FakeAuthCalls()
        val calls = database("my_app_access" to "\"a word from the future\"")
        val result = SignInRepository(auth, calls).withPassword(EMAIL, "a password")
        assertEquals(SignInResult.Failed(DataProblem.Unknown), result)
        assertTrue("sign out" in auth.made)
    }

    @Test
    fun openingTheAppOfflineKeepsTheMemberSignedIn() = runTest {
        val auth = FakeAuthCalls()
        val access = SignInRepository(auth, DatabaseByName(emptyMap())).checkAccess()
        assertEquals(DataResult.Failure(DataProblem.Offline), access)
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun askingForACodeNeverSaysThatAnAddressHasNoAccount() = runTest {
        assertEquals(SendEmailResult.Sent, SignInRepository(refused("otp_disabled"), database()).sendCode(EMAIL))
        val limited = SignInRepository(refused("over_email_send_rate_limit"), database())
        assertEquals(SendEmailResult.TooManyTries, limited.sendCode(EMAIL))
    }

    @Test
    fun theResetLinkOpensTheWebsitesPasswordPage() = runTest {
        val auth = FakeAuthCalls()
        SignInRepository(auth, database()).sendResetLink(EMAIL)
        assertTrue(auth.made.single().endsWith("/reset-password"))
    }

    @Test
    fun theEmailHashIsTheWebsitesHash() {
        // The SHA-256 of "lia@example.com", worked out outside this code.
        assertEquals("c289ddd0f48cad9b7e104b656490514e83ab762f0d38306bbd67407a2d478373", hashEmail("  Lia@Example.com "))
    }

    @Test
    fun loggingInAgainUsesTheAccountsOwnEmailAndNeverSignsOut() = runTest {
        val auth = FakeAuthCalls(email = EMAIL)
        // Without an answer to my_app_access() a normal sign-in would sign the account out.
        val calls = DatabaseByName(mapOf("sign_in_pause_until" to "null", "clear_my_sign_in_failures" to ""))
        assertEquals(SignInResult.SignedIn, SignInRepository(auth, calls).confirmWithPassword("a password"))
        assertEquals(listOf("password $EMAIL"), auth.made)
    }

    @Test
    fun aWrongPasswordCountsWhenLoggingInAgainToo() = runTest {
        val auth = FakeAuthCalls(AuthAnswer.Refused("invalid_credentials", DataProblem.Refused), EMAIL)
        val calls = database()
        assertEquals(SignInResult.WrongDetails, SignInRepository(auth, calls).confirmWithPassword("x"))
        assertTrue("record_sign_in_failure" in calls.names)
    }

    @Test
    fun loggingInAgainNeedsSomeoneSignedIn() = runTest {
        val signIn = SignInRepository(FakeAuthCalls(), database())
        val signedOut = SignInResult.Failed(DataProblem.SignedOut)
        assertEquals(signedOut, signIn.confirmWithPassword("x"))
        assertEquals(signedOut, signIn.confirmWithCode("123456", isCodeExpired = false))
        assertEquals(SendEmailResult.Failed(DataProblem.SignedOut), signIn.sendConfirmingCode())
    }
}
