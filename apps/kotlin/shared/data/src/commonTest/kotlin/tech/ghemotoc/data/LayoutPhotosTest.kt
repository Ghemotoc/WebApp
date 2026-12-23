/*
 * Tests the photos of a recipe and a how-to guide (S1-E16-15): from the chapter as get_chapter()
 * sends it (S1-E3-14) to what the screen draws.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.time.Duration

private const val DISH = "11111111-1111-4111-8111-111111111111"
private const val STEP = "22222222-2222-4222-8222-222222222222"

/** The chapter's pictures: the dish shows, a moderator removed the step's. */
private const val PICTURES =
    """"pictures":{"$DISH":{"state":"visible","bucket":"chapter-images","path":"a/dish.webp"},
       "$STEP":{"state":"removed","bucket":null,"path":null}}"""

/** Signs a file by naming it. */
private object NamedAddresses : FileAddresses {
    override suspend fun signed(bucket: String, path: String, life: Duration) = DataResult.Success("signed:$path")
}

class LayoutPhotosTest {
    @Test
    fun aRecipeHasThePhotoOfTheDishAndOfItsSteps() = runTest {
        val photos = photosOf(
            ""","layout":"recipe",$PICTURES,"layout_fields":{"picture":{"id":"$DISH","alt":"A plum cake"},
               "steps":[{"text":"Mix."},{"text":"Bake.","picture":{"id":"$STEP","alt":"The cake in the oven"}}]}""",
        )

        assertEquals("A plum cake", photos.result?.description)
        assertEquals(DISH, photos.result?.pictureId)
        // One entry a step, so a photo always stands under its own step.
        assertEquals(listOf(null, "The cake in the oven"), photos.steps.map { it?.description })
    }

    @Test
    fun aGuideHasItsPhotosTooAndAStepMayBeOnlyAPhoto() = runTest {
        val photos = photosOf(
            ""","layout":"how_to",$PICTURES,"layout_fields":{"picture":{"id":"$DISH","alt":"A paper boat"},
               "steps":[{"text":"","picture":{"id":"$STEP","alt":"The first fold"}},{"text":"Turn it."}]}""",
        )

        assertEquals("A paper boat", photos.result?.description)
        assertEquals(listOf("The first fold", null), photos.steps.map { it?.description })
    }

    @Test
    fun aPhotoShowsExactlyWhatThePictureRulesAllow() = runTest {
        val leftOut = "33333333-3333-4333-8333-333333333333"
        val photos = photosOf(
            ""","layout":"recipe",$PICTURES,"layout_fields":{"picture":{"id":"$DISH","alt":"A plum cake"},
               "steps":[{"text":"Bake.","picture":{"id":"$STEP","alt":"The oven"}},
                 {"text":"Cool.","picture":{"id":"$leftOut","alt":"The rack"}}]}""",
        )
        val pictures = PictureRepository(NamedAddresses)
        suspend fun viewOf(photo: LayoutPhoto?) = pictures.view(photo?.answer)

        assertEquals(
            DataResult.Success(PictureView.Shown("signed:a/dish.webp", "chapter-images/a/dish.webp")),
            viewOf(photos.result),
        )
        assertEquals(DataResult.Success(PictureView.Removed), viewOf(photos.steps.first()))
        // The chapter says nothing about this one, so it counts as still in its check.
        assertEquals(DataResult.Success(PictureView.BeingChecked), viewOf(photos.steps.last()))
    }

    @Test
    fun aRecipeWithoutPhotosHasNone() = runTest {
        val photos = photosOf(""","layout":"recipe","layout_fields":{"steps":[{"text":"Mix."}]}""")
        assertNull(photos.result)
        assertEquals(listOf<LayoutPhoto?>(null), photos.steps)
    }

    @Test
    fun aChapterDrawnFromItsTextHasNoPhotosOfItsOwn() = runTest {
        assertEquals(LayoutPhotos(), photosOf(",$PICTURES"))
        assertEquals(LayoutPhotos(), photosOf(""","layout":"recipe","layout_fields":{"allergens":["a_new_allergen"]}"""))
    }

    /** The photos of a chapter with [extra] fields. */
    private suspend fun photosOf(extra: String): LayoutPhotos {
        val answer = StoryRepository(FakeDatabaseCalls(chapterJson(extra))).chapter("lift", "abc12345")
        val chapter = assertIs<ChapterReading.Open>(assertIs<DataResult.Success<ChapterReading>>(answer).value).chapter
        return chapter.layoutPhotos(chapter.readLayoutFields())
    }
}
