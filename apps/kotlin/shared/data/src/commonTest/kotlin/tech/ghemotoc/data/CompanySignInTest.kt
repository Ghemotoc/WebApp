/* What Google's and Apple's pages come back with, and which buttons show (APPS-SOCIAL-1). */
package tech.ghemotoc.data

import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.FlowType
import io.github.jan.supabase.auth.MemoryCodeVerifierCache
import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.auth.minimalConfig
import io.github.jan.supabase.createSupabaseClient
import io.ktor.http.Url
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.PlatformKind
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

class CompanySignInTest {
    /** Reads what comes after the return address. */
    private fun read(rest: String): CompanyReturn = companyReturnFrom(COMPANY_RETURN_ADDRESS + rest)

    /** The companies shown while these switches are on. */
    private suspend fun shownWith(vararg on: String): List<SignInCompany> {
        val all = listOf("social_login", "social_login_google", "social_login_apple")
        val rows = all.joinToString(",", "[", "]") { """{"key":"$it","is_enabled":${it in on}}""" }
        val tables = object : TableReads {
            override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>) =
                DataResult.Success(DataJson.decodeFromString(ListSerializer(row), rows))

            override suspend fun <R> rowsWhere(
                table: String,
                columns: String,
                column: String,
                value: String,
                row: KSerializer<R>,
            ) = rows(table, columns, row)
        }
        return SignInCompaniesRepository(tables).switchedOn()
    }

    @Test
    fun theCodeIsReadAndNeverWrittenOut() {
        val answer = read("?code=a-secret-code")
        assertEquals(CompanyReturn.Code("a-secret-code"), answer)
        assertFalse("secret" in answer.toString())
    }

    @Test
    fun cancelOnTheCompanysPageIsNotAnError() {
        assertEquals(CompanyReturn.Cancelled, read("?error=access_denied&error_description=The+user+denied"))
        assertEquals(CompanyReturn.Cancelled, read("#error=access_denied"))
    }

    @Test
    fun anEmailWithAnAccountIsRecognisedInBothWordings() {
        val hidden = "?error=server_error&error_code=unexpected_failure&error_description=Error+creating+identity"
        assertEquals(CompanyReturn.HasAccount, read(hidden))
        assertEquals(CompanyReturn.HasAccount, read("#error=x&error_description=identity_link_not_requested"))
    }

    @Test
    fun anythingElseReadsAsFailed() {
        assertEquals(CompanyReturn.Failed, read("?error=server_error&code=abc"))
        assertEquals(CompanyReturn.Failed, read("?code="))
        assertEquals(CompanyReturn.Failed, read(""))
        assertEquals(CompanyReturn.Failed, companyReturnFrom("$COMPANY_RETURN_SCHEME://sign-in.example?code=abc"))
        assertEquals(CompanyReturn.Failed, companyReturnFrom("https://example.com/sign-in?code=abc"))
    }

    @Test
    fun theWebsitesOwnReturnAddressReadsTheSame() {
        assertEquals(CompanyReturn.Code("abc"), companyReturnFrom("$CHECKED_RETURN_ADDRESS?code=abc"))
        assertEquals(CompanyReturn.Cancelled, companyReturnFrom("$CHECKED_RETURN_ADDRESS?error=access_denied"))
        // An address that only starts the same is somebody else's.
        assertEquals(CompanyReturn.Failed, companyReturnFrom("$CHECKED_RETURN_ADDRESS/more?code=abc"))
        assertEquals(CompanyReturn.Failed, companyReturnFrom("${GhemotocBrand.siteUrl}.example.com$CHECKED_RETURN_PATH?code=abc"))
    }

    @Test
    fun thePageEndsAtTheWebsiteOnlyOnAPhoneThatChecksIt() {
        assertEquals("${GhemotocBrand.siteUrl}/sign-in/app-return", companyReturnAddress(isChecked = true))
        assertEquals(COMPANY_RETURN_ADDRESS, companyReturnAddress(isChecked = false))
        assertEquals(GhemotocBrand.isAndroidReturnChecked, isReturnChecked(PlatformKind.Android))
        assertEquals(GhemotocBrand.isAppleReturnChecked, isReturnChecked(PlatformKind.Ios))
    }

    @Test
    fun aClosedPageSignsNobodyInAndAsksNothing() = runTest {
        val auth = FakeAuthCalls()
        val repository = SignInRepository(auth, DatabaseByName(emptyMap()))
        assertEquals(SignInResult.Cancelled, repository.withCompanyReturn(null))
        assertTrue(auth.made.isEmpty())
    }

    @Test
    fun aButtonNeedsBothSwitches() = runTest {
        assertEquals(emptyList(), shownWith("social_login_google", "social_login_apple"))
        assertEquals(emptyList(), shownWith("social_login"))
        assertEquals(listOf(SignInCompany.Google), shownWith("social_login", "social_login_google"))
        val everySwitch = shownWith("social_login", "social_login_google", "social_login_apple")
        assertEquals(listOf(SignInCompany.Google, SignInCompany.Apple), everySwitch)
    }

    @Test
    fun noButtonShowsWhileTheSwitchesCannotBeRead() = runTest {
        assertEquals(emptyList(), SignInCompaniesRepository(UnavailableTableReads).switchedOn())
    }

    @Test
    fun theFingerprintMatchesTheStandardsOwnExample() {
        // RFC 7636, appendix B.
        val secret = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        assertEquals("E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM", fingerprintOf(secret))
        assertEquals(64, newPageSecret().length)
    }

    @Test
    fun thePageComesBackToTheAppAndHoldsOnlyTheSecretsFingerprint() = runTest {
        val secrets = MemoryCodeVerifierCache()
        val client = createSupabaseClient("https://example.supabase.co", "public-key") {
            install(Auth) {
                minimalConfig()
                codeVerifierCache = secrets
            }
        }
        val calls = SupabaseAuthCalls(client)
        val first = Url(calls.companyPage(SignInCompany.Google))
        val firstSecret = assertNotNull(secrets.loadCodeVerifier())
        assertEquals("google", first.parameters["provider"])
        assertEquals(companyReturnAddress(), first.parameters["redirect_to"])
        assertEquals("s256", first.parameters["code_challenge_method"])
        assertEquals(fingerprintOf(firstSecret), first.parameters["code_challenge"])
        assertFalse(firstSecret in first.toString())
        // Every page gets its own secret.
        val second = Url(calls.companyPage(SignInCompany.Apple))
        assertEquals("apple", second.parameters["provider"])
        assertNotEquals(first.parameters["code_challenge"], second.parameters["code_challenge"])
        // The emailed links keep working on the website only while the app-wide setting stays as it is.
        assertEquals(FlowType.IMPLICIT, client.auth.config.flowType)
    }
}
