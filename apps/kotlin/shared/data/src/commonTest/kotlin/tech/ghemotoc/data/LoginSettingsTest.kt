/* The ways to log in, the devices, and changing the email address (S1-E16-22). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlinx.coroutines.test.runTest

private const val LIA = "lia.writes@example.com"

class LoginSettingsTest {
    private val database = DatabaseByName(
        mapOf(
            "my_login_methods" to """{"outcome":"ok","has_password":true,"providers":["google"],"passkeys":[{"id":"1"}]}""",
            "list_my_sessions" to """[
                {"session_id":"old","user_agent":"Firefox","is_current":false,"last_active_at":"2026-12-01T10:00:00Z"},
                {"session_id":"new","user_agent":"Safari","is_current":false,"last_active_at":"2026-12-20T10:00:00Z"},
                {"session_id":"this","user_agent":"ktor","is_current":true,"last_active_at":"2026-11-01T10:00:00Z"}]""",
        ),
    )

    private fun refusing(code: String) =
        LoginSettingsRepository(FakeAuthCalls(AuthAnswer.Refused(code, DataProblem.Refused), LIA), database)

    @Test
    fun thisPhoneStandsFirstThenTheLatestUsed() = runTest {
        val settings = LoginSettingsRepository(FakeAuthCalls(email = LIA), database).read()
        val read = assertIs<DataResult.Success<LoginSettings>>(settings).value
        assertEquals(listOf("this", "new", "old"), read.devices.map { it.sessionId })
        assertEquals(LoginMethods(hasPassword = true, setOf("google"), passkeys = 1), read.methods)
    }

    @Test
    fun theSameAddressIsNeverSent() = runTest {
        val auth = FakeAuthCalls(email = LIA)
        val login = LoginSettingsRepository(auth, database)
        assertEquals(EmailChangeResult.SameAddress, login.changeEmail(LIA, " Lia.Writes@example.com "))
        assertEquals(emptyList(), auth.made)
        assertEquals(EmailChangeResult.CodesSent, login.changeEmail(LIA, "lia@example.com"))
    }

    @Test
    fun eachRefusalOfAnAddressSaysWhy() = runTest {
        val expected = mapOf(
            "email_address_invalid" to EmailChangeResult.InvalidAddress,
            "email_exists" to EmailChangeResult.AddressInUse,
            "over_email_send_rate_limit" to EmailChangeResult.TooManyTries,
            "something_new" to EmailChangeResult.Failed(DataProblem.Refused),
        )
        expected.forEach { (code, result) -> assertEquals(result, refusing(code).changeEmail(LIA, "lia@example.com")) }
        assertEquals(EmailCodeResult.Wrong, refusing("otp_expired").confirmEmail(LIA, "123456"))
    }

    @Test
    fun anAddressNeverReachesACrashReport() {
        assertFalse(LIA in AccountEmails(LIA, "lia@example.com").toString())
    }
}
