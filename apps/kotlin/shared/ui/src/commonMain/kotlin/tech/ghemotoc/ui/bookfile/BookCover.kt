/*
 * The cover of a downloaded classic as a picture (S1-E16-32; board B29c, page 1; the website's
 * src/features/classic-download/lib/bookCover.ts).
 *
 * It is the cover the app shows, drawn flat, by day and 1200 by 1800 pixels. The apps' covers have
 * no flag, so an anthem's file has none either.
 * Who calls it: rememberClassicBookMaker().
 * What it calls next: FlatStoryCover() and toJpeg() of each platform.
 */
package tech.ghemotoc.ui.bookfile

import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.layer.GraphicsLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.withTimeoutOrNull
import okio.ByteString
import okio.ByteString.Companion.toByteString
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.covers.FlatStoryCover
import tech.ghemotoc.ui.covers.coverFor
import tech.ghemotoc.ui.platform.toJpeg
import tech.ghemotoc.ui.story.coverSource

/** The picture's size in pixels, and how many of them stand for one dp of the drawing. */
private val pictureSize = IntSize(1200, 1800)
private const val PIXELS_PER_DP = 3f

/** The cover's width for the drawing. */
private val coverWidth = (pictureSize.width / PIXELS_PER_DP).dp

/** How long to wait for the screen to draw the cover: a page in the background draws nothing. */
private const val LONGEST_WAIT = 5_000L

/** A picture for a file, such as the finished cover: a JPEG in full color and its size in pixels. */
data class BookPicture(val jpeg: ByteString, val width: Int, val height: Int)

/** The cover while it waits to become a picture. */
internal class BookCover(private val layer: GraphicsLayer) {
    private val isDrawn = CompletableDeferred<Unit>()

    /** Tells [jpeg] that the layer holds the cover. */
    fun markDrawn() {
        isDrawn.complete(Unit)
    }

    /** The cover as a picture, or null when the screen never drew it. */
    suspend fun picture(): BookPicture? {
        withTimeoutOrNull(LONGEST_WAIT) { isDrawn.await() } ?: return null
        val jpeg = layer.toImageBitmap().toJpeg() ?: return null
        return BookPicture(jpeg.toByteString(), pictureSize.width, pictureSize.height)
    }
}

/** Lays the cover out at its full size, takes no room for it and draws it only into its layer. */
@Composable
internal fun hiddenBookCover(story: StoryPageAnswer, author: String): BookCover {
    val layer = rememberGraphicsLayer()
    val cover = remember(layer, story, author) { BookCover(layer) }
    CompositionLocalProvider(LocalDensity provides Density(PIXELS_PER_DP)) {
        Box(
            Modifier
                // The book's page already shows and says the cover.
                .clearAndSetSemantics { }
                .layout { measurable, _ ->
                    val placeable = measurable.measure(Constraints.fixed(pictureSize.width, pictureSize.height))
                    layout(0, 0) { placeable.place(0, 0) }
                }
                .drawWithContent {
                    layer.record(size = pictureSize) { this@drawWithContent.drawContent() }
                    cover.markDrawn()
                },
        ) {
            FlatStoryCover(story.title, author, coverFor(story.coverSource), coverWidth)
        }
    }
    return cover
}
