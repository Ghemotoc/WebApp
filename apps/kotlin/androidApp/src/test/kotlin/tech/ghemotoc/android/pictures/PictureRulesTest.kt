/*
 * What shows for an uploaded cover and a chapter picture at each step (APPS-PIC-1).
 * Runs against uploadedCoverPart(), answerAfter() and widestFor() in :shared:ui.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.geometry.Size
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.PictureView
import tech.ghemotoc.ui.covers.UploadedCoverPart
import tech.ghemotoc.ui.covers.uploadedCoverPart
import tech.ghemotoc.ui.pictures.PictureAnswer
import tech.ghemotoc.ui.pictures.answerAfter
import tech.ghemotoc.ui.pictures.widestFor
import kotlin.test.Test
import kotlin.test.assertEquals

class PictureRulesTest {
    private val picture = PictureView.Shown("https://example.com/signed", "covers/a.webp")
    private val known = PictureAnswer.Known(picture)

    @Test
    fun `a cover waits quietly and then shows the picture`() {
        assertEquals(UploadedCoverPart.Waiting, uploadedCoverPart(PictureAnswer.Asking, hasFailed = false))
        assertEquals(UploadedCoverPart.Picture(picture), uploadedCoverPart(known, hasFailed = false))
    }

    @Test
    fun `a cover in its check says so`() {
        val answer = PictureAnswer.Known(PictureView.BeingChecked)
        assertEquals(UploadedCoverPart.BeingChecked, uploadedCoverPart(answer, hasFailed = false))
    }

    @Test
    fun `a missing, removed or unreachable picture leaves the automatic cover`() {
        val removed = PictureAnswer.Known(PictureView.Removed)
        for (answer in listOf(PictureAnswer.Failed, PictureAnswer.Known(null), removed)) {
            assertEquals(UploadedCoverPart.Automatic, uploadedCoverPart(answer, hasFailed = false))
        }
        assertEquals(UploadedCoverPart.Automatic, uploadedCoverPart(known, hasFailed = true))
    }

    @Test
    fun `asking again without a connection keeps the picture on screen`() {
        val offline = DataResult.Failure(DataProblem.Offline)
        assertEquals(known, answerAfter(known, offline))
        assertEquals(PictureAnswer.Failed, answerAfter(PictureAnswer.Asking, offline))
        assertEquals(PictureAnswer.Failed, answerAfter(PictureAnswer.Failed, offline))
    }

    @Test
    fun `a picture taken down meanwhile leaves the screen`() {
        val removed = DataResult.Success(PictureView.Removed)
        assertEquals(PictureAnswer.Known(PictureView.Removed), answerAfter(known, removed))
    }

    @Test
    fun `a small picture never grows past its own size`() {
        assertEquals(240.dp, widestFor(Size(240f, 100f)))
        assertEquals(Dp.Infinity, widestFor(null))
        // A tall photo under a step gets narrower, so it stays under the height it may take.
        assertEquals(150.dp, widestFor(Size(600f, 1200f), tallest = 300.dp))
        assertEquals(240.dp, widestFor(Size(240f, 100f), tallest = 300.dp))
        assertEquals(Dp.Infinity, widestFor(Size.Unspecified))
    }
}
