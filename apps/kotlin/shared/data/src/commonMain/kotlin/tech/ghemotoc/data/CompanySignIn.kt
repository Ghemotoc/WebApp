/*
 * Continue with Google and Continue with Apple, without any drawing (APPS-SOCIAL-1; board H05).
 * Who calls it: CompanySignInFlow in :shared:ui, through GhemotocBackend.signInCompanies, and
 * SignInRepository, which reads the address the phone's browser comes back with.
 * What it calls next: TableReads for the switches.
 *
 * How it works: the phone opens the company's own page in a browser sheet. Afterwards Supabase
 * Auth sends the browser to [COMPANY_RETURN_ADDRESS], which only the phone's apps can open, with a
 * code that works once. The app swaps the code for a session together with a secret it kept on the
 * phone (PKCE), so a code from our page that another app got hold of is worth nothing.
 *
 * What this doesn't stop: any app may register the same scheme and open a page of its own. Only a
 * web address the phone checks against ghemotoc.tech does; that needs the store accounts' signing
 * keys, so the return address changes to one before the apps are in the stores.
 */
package tech.ghemotoc.data

import io.ktor.http.Parameters
import io.ktor.http.parseQueryString
import okio.ByteString.Companion.encodeUtf8
import kotlin.uuid.ExperimentalUuidApi
import kotlin.uuid.Uuid

/** The first part of the return address: the app's own ID, the same on both phones. */
const val COMPANY_RETURN_SCHEME: String = "tech.ghemotoc.app"

/**
 * Where the browser goes after the company's page. Supabase Auth sends people only to addresses on
 * its list (Authentication, URL configuration), so this one has to be on it.
 */
const val COMPANY_RETURN_ADDRESS: String = "$COMPANY_RETURN_SCHEME://sign-in"

/**
 * A fresh secret for one page: 64 letters and digits from the phone's secure random numbers, which
 * Uuid.random() promises to use (RFC 7636, section 4.1, asks for 43 to 128).
 */
@OptIn(ExperimentalUuidApi::class)
internal fun newPageSecret(): String = Uuid.random().toHexString() + Uuid.random().toHexString()

/** The secret's fingerprint, as RFC 7636, section 4.2, writes it: SHA-256 in base64url, no padding. */
internal fun fingerprintOf(secret: String): String = secret.encodeUtf8().sha256().base64Url().trimEnd('=')

/** What the return address says. */
internal sealed interface CompanyReturn {
    /** It worked. @property code swapped once for a session. */
    data class Code(val code: String) : CompanyReturn {
        // Written by hand so a log can never hold the code (rule 12).
        override fun toString(): String = "Code"
    }

    /** The person pressed Cancel on the company's page. */
    data object Cancelled : CompanyReturn

    /** The email address already has an account, and accounts never merge on their own. */
    data object HasAccount : CompanyReturn

    /** Anything else. */
    data object Failed : CompanyReturn
}

/**
 * Reads a return address, with the website's cases (src/features/auth/api/socialReturn.ts).
 * Supabase Auth puts what it has to say after "?" or after "#".
 */
internal fun companyReturnFrom(address: String): CompanyReturn {
    if (!address.startsWith("$COMPANY_RETURN_ADDRESS?") && !address.startsWith("$COMPANY_RETURN_ADDRESS#")) {
        return CompanyReturn.Failed
    }
    // Step 1: an error wins over everything else in the address.
    val query = parseQueryString(address.substringBefore('#').substringAfter('?', ""))
    val fragment = parseQueryString(address.substringAfter('#', ""))
    val error = errorIn(query) ?: errorIn(fragment)
    if (error != null) return error
    // Step 2: otherwise there has to be a code.
    val code = query["code"]
    return if (code.isNullOrBlank()) CompanyReturn.Failed else CompanyReturn.Code(code)
}

/** The error these words name, or null when they name none. */
private fun errorIn(words: Parameters): CompanyReturn? {
    val code = words["error_code"] ?: words["error"]
    val description = words["error_description"].orEmpty().lowercase()
    if (code == null && description.isEmpty()) return null
    // The database refuses to add a company to an account that is set up. Supabase Auth hides the
    // database's own words and says only "Error creating identity" (seen live, 12 Dec 2026).
    val isIdentityRefused = code == "unexpected_failure" && "error creating identity" in description
    return when {
        "identity_link_not_requested" in description || isIdentityRefused -> CompanyReturn.HasAccount
        code == "access_denied" -> CompanyReturn.Cancelled
        else -> CompanyReturn.Failed
    }
}

/** Says which companies people can continue with now. */
class SignInCompaniesRepository internal constructor(private val tables: TableReads) {
    /**
     * The companies switched on, in the board's order: social_login and the company's own switch
     * are both on (SOCIAL-1, Robert, 12 Dec 2026). None while the switches can't be read, so no
     * button leads to a page that isn't set up.
     */
    suspend fun switchedOn(): List<SignInCompany> {
        val answer = tables.rows("feature_flags", "key,is_enabled", FlagRow.serializer())
        val flags = (answer as? DataResult.Success)?.value ?: return emptyList()
        if (!flags.isOn("social_login", otherwise = false)) return emptyList()
        return SignInCompany.entries.filter { flags.isOn(switchOf(it), otherwise = false) }
    }
}

/** The company's own switch in feature_flags. */
private fun switchOf(company: SignInCompany): String = when (company) {
    SignInCompany.Google -> "social_login_google"
    SignInCompany.Apple -> "social_login_apple"
}
