/* Which pages of the website open in the app (S1-E16-23). */
package tech.ghemotoc.android.navigation

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.routeForSitePath

class SitePathTest {
    @Test
    fun `stories, chapters and people open in the app`() {
        assertEquals(AppRoute.Story("salt"), routeForSitePath("/s/salt"))
        assertEquals(AppRoute.Chapter("salt", "abcd1234"), routeForSitePath("/s/salt/abcd1234"))
        assertEquals(AppRoute.Chapter("salt", "abcd1234"), routeForSitePath("/s/salt/abcd1234/p12-15"))
        assertEquals(AppRoute.Writer("inkwolf"), routeForSitePath("/u/inkwolf"))
        assertEquals(AppRoute.SettingsPart(SettingsPage.Privacy), routeForSitePath("/settings#privacy"))
    }

    @Test
    fun `a comment and a page the app doesn't have open on the website`() {
        assertNull(routeForSitePath("/s/salt/abcd1234#comment-1"))
        assertNull(routeForSitePath("/settings#teacher-badge"))
        assertNull(routeForSitePath("/spaces/class-7b"))
        assertNull(routeForSitePath("/my-reports#SR-1"))
    }

    @Test
    fun `the Inbox's screens come back after the phone closed the app`() {
        for (route in listOf(AppRoute.Inbox, AppRoute.MessageRequests, AppRoute.Chat("inkwolf"))) {
            assertEquals(route, AppRoute.fromKey(route.key))
        }
    }
}
