/* Which pages of the website open in the app (S1-E16-23). */
package tech.ghemotoc.android.navigation

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.routeForSitePath
import tech.ghemotoc.ui.prompts.WritingKind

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
    fun `a link to a comment opens the chapter's comments at it`() {
        assertEquals(AppRoute.ChapterComments("salt", "abcd1234", "c1"), routeForSitePath("/s/salt/abcd1234#comment-c1"))
        for (route in listOf(AppRoute.ChapterComments("salt", "abcd1234", "c1"), AppRoute.ChapterComments("salt", "abcd1234"))) {
            assertEquals(route, AppRoute.fromKey(route.key))
        }
    }

    @Test
    fun `a link to a story never leaves the app, whatever place it names`() {
        for (place in listOf("#paragraph-4", "#paragraph-earlier", "#comment-", "#something-new")) {
            assertEquals(AppRoute.Chapter("salt", "abcd1234"), routeForSitePath("/s/salt/abcd1234$place"))
        }
        assertEquals(AppRoute.Story("salt"), routeForSitePath("/s/salt#comment-c1"))
    }

    @Test
    fun `the pages of the account that the app has open there`() {
        assertEquals(AppRoute.AgeCheck, routeForSitePath("/age-check"))
        assertEquals(AppRoute.AskParent, routeForSitePath("/parent-consent"))
        assertEquals(AppRoute.SettingsPart(SettingsPage.EmailAndSignIn), routeForSitePath("/settings#ways-to-log-in"))
        assertEquals(AppRoute.SettingsPart(SettingsPage.DownloadData), routeForSitePath("/settings#download-my-data"))
        assertEquals(AppRoute.SettingsPart(SettingsPage.DataRequests), routeForSitePath("/settings#data-requests"))
    }

    @Test
    fun `the settings of a story open in the app`() {
        assertEquals(AppRoute.StorySettings("salt"), routeForSitePath("/write/s/salt/settings"))
    }

    @Test
    fun `the languages of a story open in the app`() {
        assertEquals(AppRoute.StoryLanguages("salt"), routeForSitePath("/write/s/salt/languages"))
    }

    @Test
    fun `story stats open in the app, for every story or for one`() {
        assertEquals(AppRoute.StoryStats(), routeForSitePath("/write/stats"))
        assertEquals(AppRoute.ReaderComments, routeForSitePath("/write/comments"))
        assertEquals(AppRoute.StoryStats("salt"), routeForSitePath("/write/stats/salt"))
        assertEquals(AppRoute.WritingDays, routeForSitePath("/settings#writing-days"))
    }

    @Test
    fun `reading days open in the app`() {
        assertEquals(AppRoute.ReadingDays, routeForSitePath("/settings#reading-days"))
    }

    @Test
    fun `a page the app doesn't have opens on the website`() {
        assertNull(routeForSitePath("/settings#teacher-badge"))
        assertNull(routeForSitePath("/spaces/class-7b/settings"))
        assertNull(routeForSitePath("/spaces/new"))
        assertNull(routeForSitePath("/my-reports/old"))
    }

    @Test
    fun `reports and one decision open in the app`() {
        val page = AppRoute.SettingsPart(SettingsPage.ReportsAndDecisions)
        val decision = AppRoute.Decision("S-000123")
        assertEquals(page, routeForSitePath("/my-reports"))
        assertEquals(page, routeForSitePath("/my-reports#R-000009"))
        assertEquals(decision, routeForSitePath("/my-reports#S-000123"))
        for (route in listOf(page, decision, AppRoute.SentReport("R-000009"))) assertEquals(route, AppRoute.fromKey(route.key))
    }

    @Test
    fun `a message from the team opens in the app`() {
        val message = AppRoute.TeamMessage("note-9")
        assertEquals(message, routeForSitePath("/inbox?note=note-9"))
        assertEquals(message, routeForSitePath("/inbox?note=note-9&from=email"))
        assertEquals(message, AppRoute.fromKey(message.key))
        assertEquals(AppRoute.Inbox, routeForSitePath("/inbox"))
        assertEquals(AppRoute.Inbox, routeForSitePath("/inbox?note="))
        assertNull(routeForSitePath("/inbox/old"))
    }

    @Test
    fun `the Inbox's screens come back after the phone closed the app`() {
        for (route in listOf(AppRoute.Inbox, AppRoute.MessageRequests, AppRoute.Chat("inkwolf"))) {
            assertEquals(route, AppRoute.fromKey(route.key))
        }
    }

    @Test
    fun `forums, threads and spaces open in the app`() {
        assertEquals(AppRoute.Together, routeForSitePath("/forums"))
        assertEquals(AppRoute.Forum("writing-help"), routeForSitePath("/forums/writing-help"))
        assertEquals(AppRoute.Series("under-slanic"), routeForSitePath("/series/under-slanic"))
        assertEquals(AppRoute.Thread(12), routeForSitePath("/forums/writing-help/12"))
        assertEquals(AppRoute.Thread(12, post = 30), routeForSitePath("/forums/writing-help/12?post=30"))
        assertEquals(AppRoute.Spaces, routeForSitePath("/spaces"))
        assertEquals(AppRoute.Space("class-7b"), routeForSitePath("/spaces/class-7b"))
    }

    @Test
    fun `a class code, a class's stories and certificates open in the app`() {
        assertEquals(AppRoute.JoinClass(), routeForSitePath("/class"))
        assertEquals(AppRoute.JoinClass("AB12CD34"), routeForSitePath("/class/AB12CD34"))
        assertEquals(AppRoute.ClassStories("class-7b"), routeForSitePath("/spaces/class-7b/stories"))
        assertEquals(AppRoute.Certificates, routeForSitePath("/certificates"))
        assertEquals(AppRoute.Certificate("c-1"), routeForSitePath("/certificates/c-1"))
        assertNull(routeForSitePath("/spaces/class-7b/points"))
        val routes = listOf(AppRoute.JoinClass(), AppRoute.JoinClass("AB12"), AppRoute.ClassStories("x"), AppRoute.Certificate("c"))
        for (route in routes + AppRoute.Certificates) assertEquals(route, AppRoute.fromKey(route.key))
    }

    @Test
    fun `the page of prompts opens in the app, on the prompt a link names`() {
        assertEquals(AppRoute.Prompts, routeForSitePath("/prompts"))
        assertEquals(AppRoute.EarlierPrompts("p-1"), routeForSitePath("/prompts#p-1"))
        for (route in listOf(AppRoute.Prompts, AppRoute.EarlierPrompts("p-1"))) assertEquals(route, AppRoute.fromKey(route.key))
    }

    @Test
    fun `the library of prompts opens in the app`() {
        val pages = mapOf(
            "/prompts/stories" to AppRoute.PromptList(WritingKind.Story),
            "/prompts/poems/nature" to AppRoute.PromptList(WritingKind.Poem, "nature"),
            "/prompts/the-quiet-dragon-2" to AppRoute.LibraryPrompt(2),
            "/prompts/earlier" to AppRoute.EarlierPrompts(),
        )
        for ((page, route) in pages) {
            assertEquals(route, routeForSitePath(page), page)
            assertEquals(route, AppRoute.fromKey(route.key), page)
        }
    }

    @Test
    fun `a page of prompts or names that the app doesn't know opens on the website`() {
        for (page in listOf("/prompts/fantasy", "/prompts/poems/gone", "/ro/prompts", "/sv/character-names")) assertNull(routeForSitePath(page), page)
    }

    @Test
    fun `the names for characters open in the app`() {
        val pages = mapOf(
            "/character-names" to AppRoute.CharacterNames(),
            "/character-names/swedish/a/2" to AppRoute.NamesByLetter(NamesKind.First, "swedish", "a"),
            "/character-last-names/romanian" to AppRoute.CharacterNames(NamesKind.Last, "romanian"),
        )
        for ((page, route) in pages) {
            assertEquals(route, routeForSitePath(page), page)
            assertEquals(route, AppRoute.fromKey(route.key), page)
        }
    }

    @Test
    fun `the writing guides open in the app, and an area's and an author's page on the website`() {
        assertEquals(AppRoute.Guides, routeForSitePath("/guides"))
        assertEquals(AppRoute.Guide("how-to-start-a-story"), routeForSitePath("/guides/start/how-to-start-a-story"))
        assertNull(routeForSitePath("/guides/start"))
        assertNull(routeForSitePath("/guides/authors/robert"))
        for (route in listOf(AppRoute.Guides, AppRoute.Guide("x"))) assertEquals(route, AppRoute.fromKey(route.key))
    }

    @Test
    fun `a classic writer's page opens in the app`() {
        assertEquals(AppRoute.Author("ana-vesper"), routeForSitePath("/authors/ana-vesper"))
        assertNull(routeForSitePath("/authors"))
        assertEquals(AppRoute.Author("ana-vesper"), AppRoute.fromKey(AppRoute.Author("ana-vesper").key))
    }
}
