/*
 * Tests which stories may show a Download button (S1-E16-32).
 * Who calls it: `./gradlew :androidApp:testDebugUnitTest`.
 * What it calls next: mayHaveDownload.
 */
package tech.ghemotoc.android.bookfile

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.android.story.storyPage
import tech.ghemotoc.android.story.withChapter
import tech.ghemotoc.core.api.ClassicAuthorAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer.Status
import tech.ghemotoc.ui.bookfile.mayHaveDownload

class ClassicFactsTest {
    private val classic = storyPage().run { copy(writer = writer.copy(classicAuthor = ClassicAuthorAnswer("Victor Hugo"))) }

    @Test
    fun `a public classic may have a download, a member's story never`() {
        assertTrue(classic.mayHaveDownload)
        assertFalse(storyPage().mayHaveDownload)
    }

    @Test
    fun `a classic that this reader can't open has none`() {
        assertFalse(classic.copy(isPublic = false).mayHaveDownload)
        assertFalse(classic.copy(unavailableHere = true).mayHaveDownload)
        assertFalse(classic.copy(matureGate = "answer").mayHaveDownload)
    }

    @Test
    fun `every chapter must fit in a file`() {
        assertTrue(classic.withChapter(2) { it.copy(layout = "poem") }.mayHaveDownload)
        assertFalse(classic.withChapter(2) { it.copy(layout = "recipe") }.mayHaveDownload)
        assertFalse(classic.withChapter(2) { it.copy(isTranslated = false) }.mayHaveDownload)
    }

    @Test
    fun `a chapter that isn't published doesn't count`() {
        assertTrue(classic.withChapter(2) { it.copy(layout = "recipe", status = Status.DRAFT) }.mayHaveDownload)
        assertFalse(classic.copy(chapters = emptyList()).mayHaveDownload)
    }
}
