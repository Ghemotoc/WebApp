/*
 * Tests for a foldable phone held half open like a book (S1-E16-39): when it counts, and which page
 * stands beside which list. BookWalk.kt bends the whole app.
 */
package tech.ghemotoc.android.frame

import android.graphics.Rect
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.window.layout.FoldingFeature
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.components.Fold
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.holdsBeside

private val TwoPixelsADp = Density(2f)

/** A hinge at [bounds], in pixels. */
private class Hinge(
    override val bounds: Rect,
    override val state: FoldingFeature.State = FoldingFeature.State.HALF_OPENED,
    override val orientation: FoldingFeature.Orientation = FoldingFeature.Orientation.VERTICAL,
) : FoldingFeature {
    override val isSeparating = true
    override val occlusionType = FoldingFeature.OcclusionType.NONE
}

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = android.app.Application::class)
class BookPostureTest {
    private val inTheMiddle = Rect(800, 0, 800, 1600)

    private fun fold(hinge: FoldingFeature, width: Dp = 802.dp): Fold? = foldOf(hinge, width, TwoPixelsADp)

    @Test
    fun aPhoneHalfOpenLikeABookFoldsWhereItsHingeIs() {
        assertEquals(Fold(400.dp, 400.dp), fold(Hinge(inTheMiddle)))
    }

    @Test
    fun aFlatPhoneAndOneBentLikeALaptopShowOnePage() {
        assertNull(fold(Hinge(inTheMiddle, state = FoldingFeature.State.FLAT)))
        assertNull(fold(Hinge(inTheMiddle, orientation = FoldingFeature.Orientation.HORIZONTAL)))
    }

    @Test
    fun aHalfTooNarrowForAPageShowsOnePage() {
        assertNull(fold(Hinge(inTheMiddle), width = 700.dp))
    }

    @Test
    fun aListHoldsThePagesOfItsOwnRows() {
        assertTrue(MenuPage.Home.holdsBeside(AppRoute.Story("a")))
        assertTrue(MenuPage.Inbox.holdsBeside(AppRoute.Chat("mira")))
        assertTrue(AppRoute.Forum("writing-help").holdsBeside(AppRoute.Thread(12)))
        assertTrue(AppRoute.StoryContents("a").holdsBeside(AppRoute.Chapter("a", "c1")))
        assertTrue(AppRoute.Atlas("a", AtlasPage.Characters).holdsBeside(AppRoute.Atlas("a", AtlasPage.Character, "1")))
    }

    @Test
    fun anyOtherPageOpensAlone() {
        assertFalse(MenuPage.Home.holdsBeside(AppRoute.Search))
        assertFalse(MenuPage.Profile.holdsBeside(AppRoute.Story("a")))
        assertFalse(AppRoute.Story("a").holdsBeside(AppRoute.Chapter("a", "c1")), "A story's page is no list.")
        assertFalse(AppRoute.StoryContents("a").holdsBeside(AppRoute.Chapter("b", "c1")), "A chapter of another story.")
        assertFalse(AppRoute.Forum("writing-help").holdsBeside(AppRoute.Writer("mira")))
    }
}
