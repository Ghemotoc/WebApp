/* Which page stands beside the list of stories (S1-E16-33). */
package tech.ghemotoc.android.write

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.data.MyChapter
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.WritingOff
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.write.WriteContent
import tech.ghemotoc.ui.write.firstPageOf
import tech.ghemotoc.ui.write.pageOf
import tech.ghemotoc.ui.write.storyOf

class OpenPageTest {
    private fun chapter(code: String, position: Int, status: String, savedAt: String) =
        MyChapter(code, position, status = status, draftSavedAt = savedAt)

    private fun story(slug: String, vararg chapters: MyChapter) =
        MyStory(slug, title = slug, categorySlug = "fiction", isCompleted = false, chapters = chapters.toList(), createdAt = "2026-12-01")

    private val lift = story("lift", chapter("l1", 1, "published", "2026-12-20"), chapter("l2", 2, "draft", "2026-12-21"), chapter("l3", 3, "published", "2026-12-24"))
    private val salt = story("salt", chapter("s1", 1, "published", "2026-12-25"), chapter("s2", 2, "published", "2026-12-24"))
    private val new = story("new")

    @Test
    fun `a story opens its draft, else its last chapter, else the page that adds one`() {
        assertEquals(AppRoute.ChapterEditor("l2"), pageOf(lift))
        assertEquals(AppRoute.ChapterEditor("s2"), pageOf(salt))
        assertEquals(AppRoute.StoryChapters("new"), pageOf(new))
    }

    @Test
    fun `the tab opens on the draft to go on with, else on the story worked on last`() {
        assertEquals(AppRoute.ChapterEditor("l2"), firstPageOf(WriteContent(off = null, listOf(salt, lift))))
        assertEquals(AppRoute.ChapterEditor("s2"), firstPageOf(WriteContent(off = null, listOf(salt, new))))
    }

    @Test
    fun `nothing stands beside the list while writing is off or there is no story`() {
        assertNull(firstPageOf(WriteContent(WritingOff.AgeCheckNeeded, listOf(lift))))
        assertNull(firstPageOf(WriteContent(off = null, emptyList())))
    }

    @Test
    fun `the open page marks its own story in the list`() {
        val content = WriteContent(off = null, listOf(salt, lift, new))
        assertEquals(lift, content.storyOf(AppRoute.ChapterEditor("l3")))
        assertEquals(new, content.storyOf(AppRoute.StoryChapters("new")))
        assertNull(content.storyOf(AppRoute.ChapterEditor("gone")))
    }
}
