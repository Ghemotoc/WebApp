/*
 * The photos of a recipe or a how-to (S1-E16-44): where each one goes and when none is taken.
 */
package tech.ghemotoc.android.recipes

import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.ImageBitmapConfig
import androidx.compose.ui.graphics.colorspace.ColorSpaces
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.core.rules.LayoutPhoto
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.core.rules.StepRow
import tech.ghemotoc.data.ReadyPicture
import tech.ghemotoc.ui.pictures.PickedPicture
import tech.ghemotoc.ui.recipes.OpenStep
import tech.ghemotoc.ui.recipes.PhotoSpot
import tech.ghemotoc.ui.recipes.PhotoWindow
import tech.ghemotoc.ui.recipes.RowList
import tech.ghemotoc.ui.write.MOST_PICTURES

private const val PHOTO = "6f1a0f8e-1111-4222-8333-444455556666"
private val twoSteps = RecipeDraft(steps = listOf(StepRow("Mix."), StepRow("Bake.")))

/** A photo as the phone's photos give it; no test here draws it. */
private val PICKED = PickedPicture(
    ReadyPicture(ByteArray(0), "loaf.jpg"),
    object : ImageBitmap {
        override val width = 1
        override val height = 1
        override val colorSpace = ColorSpaces.Srgb
        override val hasAlpha = false
        override val config = ImageBitmapConfig.Argb8888

        override fun prepareToDraw() = Unit

        override fun readPixels(buffer: IntArray, startX: Int, startY: Int, width: Int, height: Int, bufferOffset: Int, stride: Int) = Unit
    },
)

class LayoutPhotosTest {
    private fun Cook.pick(spot: PhotoSpot): PhotoWindow.New {
        assertTrue(page.photos.ask(spot))
        page.photos.picked(PICKED)
        return page.photos.window as PhotoWindow.New
    }

    @Test
    fun `the photo at the top is saved at once, with its words`() {
        val cook = Cook()
        val sent = cook.pick(PhotoSpot.Top)
        assertFalse(sent.sending.isReplacing)
        cook.page.photos.arrived(sent, PHOTO, "A loaf.")
        assertNull(cook.page.photos.window)
        assertEquals(LayoutPhoto(PHOTO, "A loaf."), cook.recipe.photo)
        cook.page.photos.describe(PhotoSpot.Top, "Two loaves.")
        assertEquals("Two loaves.", cook.recipe.photo?.alt)
        // Another photo in its place keeps the words to start from.
        assertEquals("Two loaves.", cook.pick(PhotoSpot.Top).sending.alt)
        cook.page.photos.remove(PhotoSpot.Top)
        assertNull(cook.recipe.photo)
    }

    @Test
    fun `a step's photo is saved with the step`() {
        val cook = Cook(twoSteps)
        cook.page.openRow(RowList.Steps, 1)
        cook.page.photos.arrived(cook.pick(PhotoSpot.Step), PHOTO, "The oven.")
        assertNull(cook.saved)
        cook.page.finishRow()
        assertEquals(listOf(null, LayoutPhoto(PHOTO, "The oven.")), cook.recipe.steps.map { it.photo })
    }

    @Test
    fun `a photo that arrives late never lands in another step`() {
        val cook = Cook(twoSteps)
        cook.page.openRow(RowList.Steps, 0)
        val sent = cook.pick(PhotoSpot.Step)
        cook.page.photos.close()
        cook.page.openRow(RowList.Steps, 1)
        cook.page.photos.arrived(sent, PHOTO, "The bowl.")
        assertNull(cook.open<OpenStep>().photo)
    }

    @Test
    fun `a full chapter takes no more photos and says so beside that spot only`() {
        val photo = LayoutPhoto(PHOTO, "A step.")
        val cook = Cook(RecipeDraft(steps = List(MOST_PICTURES) { StepRow("Step.", photo = photo) } + StepRow("The last.")))
        cook.page.openRow(RowList.Steps, MOST_PICTURES)
        assertFalse(cook.page.photos.ask(PhotoSpot.Step))
        assertTrue(cook.page.photos.refusalAt(PhotoSpot.Step)!!.isTooMany)
        assertNull(cook.page.photos.refusalAt(PhotoSpot.Top))
        cook.page.openRow(RowList.Steps, 0)
        assertNull(cook.page.photos.refusalAt(PhotoSpot.Step))
        // One in the place of another is fine.
        assertTrue(cook.page.photos.ask(PhotoSpot.Step))
    }

    @Test
    fun `a file this phone can't read is refused`() {
        val cook = Cook()
        cook.page.photos.ask(PhotoSpot.Top)
        cook.page.photos.picked(null)
        assertNull(cook.page.photos.window)
        assertNotNull(cook.page.photos.refusalAt(PhotoSpot.Top))
        assertFalse(cook.page.photos.refusalAt(PhotoSpot.Top)!!.isTooMany)
    }
}
