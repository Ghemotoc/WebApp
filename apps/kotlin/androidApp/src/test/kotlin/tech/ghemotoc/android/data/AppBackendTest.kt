/*
 * Tests for how the Android app picks its backend from the build settings (APPS-ANDROID-9).
 * Run with `./gradlew :androidApp:testDebugUnitTest`; CI runs it in apps.yml.
 */
package tech.ghemotoc.android.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertSame
import tech.ghemotoc.data.GhemotocBackend

class AppBackendTest {
    private val projectAddress = "https://example-project.supabase.co"
    private val publicKey = "sb_publishable_example"

    @Test
    fun emptySettingsGiveNoConfig() {
        assertNull(configFor("", ""))
        assertNull(configFor(projectAddress, ""))
    }

    @Test
    fun theSecretKeyIsNeverAccepted() {
        assertNull(configFor(projectAddress, "sb_secret_example"))
    }

    @Test
    fun aPlainHttpAddressOutsideTheComputerIsRefused() {
        assertNull(configFor("http://example-project.supabase.co", publicKey))
    }

    @Test
    fun theEmulatorCanReachTheLocalDatabase() {
        assertNotNull(configFor("http://10.0.2.2:54321", publicKey))
    }

    @Test
    fun goodSettingsConnectOnce() {
        val fakeBackend = GhemotocBackend.unavailable()
        var connections = 0
        val backend = backendFor(projectAddress, publicKey) { config ->
            connections += 1
            assertEquals(projectAddress, config.databaseUrl)
            fakeBackend
        }
        assertSame(fakeBackend, backend)
        assertEquals(1, connections)
    }

    @Test
    fun badSettingsNeverTryToConnect() {
        var tried = false
        backendFor("", "") { tried = true; GhemotocBackend.unavailable() }
        assertFalse(tried)
    }
}
