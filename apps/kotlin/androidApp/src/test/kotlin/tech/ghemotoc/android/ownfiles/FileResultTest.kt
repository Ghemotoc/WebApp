/*
 * What the Download windows of a writer's own work decide without a screen (S1-E16-41).
 * Who calls it: the Android unit tests.
 */
package tech.ghemotoc.android.ownfiles

import androidx.compose.runtime.saveable.SaverScope
import kotlin.test.Test
import kotlin.test.assertEquals
import okio.Path.Companion.toPath
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.OwnChapterRow
import tech.ghemotoc.ui.bookfile.BookFile
import tech.ghemotoc.ui.ownfiles.FileFault
import tech.ghemotoc.ui.ownfiles.FilePhase
import tech.ghemotoc.ui.ownfiles.FilePhaseSaver
import tech.ghemotoc.ui.ownfiles.FileResult
import tech.ghemotoc.ui.ownfiles.OwnFormat
import tech.ghemotoc.ui.ownfiles.StoryChoice
import tech.ghemotoc.ui.ownfiles.StoryPart
import tech.ghemotoc.ui.ownfiles.atlasFileName
import tech.ghemotoc.ui.ownfiles.chaptersFor
import tech.ghemotoc.ui.ownfiles.faultOf
import tech.ghemotoc.ui.ownfiles.fileNameOfSlug
import tech.ghemotoc.ui.ownfiles.freeName
import tech.ghemotoc.ui.ownfiles.phaseAfter
import tech.ghemotoc.ui.ownfiles.storyFileName

class FileResultTest {
    private val file = BookFile("the-lift.md", "/cache/books/the-lift.md".toPath(), OwnFormat.MARKDOWN)

    /** Kept in the phone's memory and read back. */
    private fun afterATurn(phase: FilePhase): FilePhase? =
        with(FilePhaseSaver) { SaverScope { true }.save(phase) }?.let(FilePhaseSaver::restore)

    @Test
    fun `a finished file waits, and a missing one says why`() {
        assertEquals(FilePhase.Ready(file), phaseAfter(FileResult.Made(file)))
        assertEquals(FilePhase.Failed(FileFault.NO_PDF), phaseAfter(FileResult.NotMade(FileFault.NO_PDF)))
    }

    @Test
    fun `only a phone without a connection says so`() {
        assertEquals(FileFault.NO_CONNECTION, faultOf(DataProblem.Offline))
        assertEquals(FileFault.NOT_MADE, faultOf(DataProblem.ServerError))
    }

    @Test
    fun `turning the phone keeps the file and the work, and lets a fault go`() {
        val kept = listOf(FilePhase.Choosing, FilePhase.Making, FilePhase.Ready(file), FilePhase.Saved("the-lift.md"))
        kept.forEach { assertEquals(it, afterATurn(it)) }
        assertEquals(FilePhase.Choosing, afterATurn(FilePhase.Failed(FileFault.NOT_MADE)))
    }

    @Test
    fun `a story's file is called after its address, with the chapter's number for one chapter`() {
        assertEquals("the-lift.docx", storyFileName("the-lift", StoryChoice(StoryPart.WHOLE, 3, OwnFormat.WORD)))
        assertEquals("the-lift-3.pdf", storyFileName("the-lift", StoryChoice(StoryPart.CHAPTER, 3, OwnFormat.PDF)))
        assertEquals("story", fileNameOfSlug(""))
        assertEquals("-------", fileNameOfSlug("../../x".replace('x', '/')))
    }

    @Test
    fun `an Atlas is called after its title, without letters a computer refuses`() {
        assertEquals("Who am I Atlas 28 December 2026.pdf", atlasFileName("Who: am I?", "Atlas", "28 December 2026"))
        assertEquals("Lift Atlas 28 December 2026.pdf", atlasFileName("Lift", "Atlas", "28\u00A0December 2026"))
    }

    @Test
    fun `two stories never write to one name`() {
        val taken = mutableSetOf<String>()
        assertEquals(listOf("lift", "lift-2", "lift-3", "sea"), listOf("lift", "lift", "lift", "sea").map { freeName(it, taken) })
    }

    @Test
    fun `drafts are in the file only when they are asked for`() {
        val chapters = listOf(chapter(1, "published"), chapter(2, "draft"), chapter(3, "published"))
        fun places(part: StoryPart) = chaptersFor(StoryChoice(part, 2, OwnFormat.WORD), chapters).map { it.position }

        assertEquals(listOf(1, 2, 3), places(StoryPart.WHOLE))
        assertEquals(listOf(1, 3), places(StoryPart.PUBLISHED))
        assertEquals(listOf(2), places(StoryPart.CHAPTER))
    }

    private fun chapter(place: Int, status: String) = OwnChapterRow(id = "c$place", storyId = "s", position = place, status = status)
}
