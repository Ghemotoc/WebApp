package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class BackendConfigTest {
    // A JWT payload of {"role":"service_role"} and {"role":"anon"}, base64url without padding.
    private val serviceRoleJwt = "eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoic2VydmljZV9yb2xlIn0.signature"
    private val anonJwt = "eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoiYW5vbiJ9.signature"

    @Test
    fun aHttpsAddressAndPublicKeyAreAccepted() {
        val config = BackendConfig.of(" https://example.supabase.co/ ", "sb_publishable_abc")
        assertEquals("https://example.supabase.co", config.databaseUrl)
        assertEquals("sb_publishable_abc", config.publicKey)
    }

    @Test
    fun theLocalDatabaseMayUsePlainHttp() {
        BackendConfig.of("http://10.0.2.2:54321", anonJwt)
        BackendConfig.of("http://127.0.0.1:54321", anonJwt)
    }

    @Test
    fun anAddressOnTheInternetMustUseHttps() {
        assertFailsWith<IllegalArgumentException> { BackendConfig.of("http://example.supabase.co", anonJwt) }
    }

    @Test
    fun missingValuesAreRefused() {
        assertFailsWith<IllegalArgumentException> { BackendConfig.of("", anonJwt) }
        assertFailsWith<IllegalArgumentException> { BackendConfig.of("https://example.supabase.co", "  ") }
    }

    @Test
    fun aSecretKeyNeverReachesAnApp() {
        assertFailsWith<IllegalArgumentException> { BackendConfig.of("https://example.supabase.co", "sb_secret_abc") }
        assertFailsWith<IllegalArgumentException> { BackendConfig.of("https://example.supabase.co", serviceRoleJwt) }
    }

    @Test
    fun theAnonJwtIsNotSecret() {
        assertFalse(isSecretKey(anonJwt))
        assertTrue(isSecretKey(serviceRoleJwt))
    }

    @Test
    fun base64UrlDecodesWithoutPadding() {
        assertEquals("{\"role\":\"anon\"}", decodeBase64Url("eyJyb2xlIjoiYW5vbiJ9"))
        assertEquals(null, decodeBase64Url("not base64!"))
    }
}
