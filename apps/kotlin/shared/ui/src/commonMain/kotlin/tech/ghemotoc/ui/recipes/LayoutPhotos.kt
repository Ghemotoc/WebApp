/*
 * The photo at the top of a recipe or a how-to and the one of the open step, while they are picked,
 * described and sent (S1-E16-44; board D25e's menu on boards D26 and D27).
 * Who calls it: LayoutPage has one; PhotoPart.kt draws the photos and their windows.
 * What it calls next: LayoutPage, whose draft the photos are part of.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import tech.ghemotoc.core.rules.LayoutPhoto
import tech.ghemotoc.ui.pictures.PickedPicture
import tech.ghemotoc.ui.write.MOST_PICTURES
import tech.ghemotoc.ui.write.PhotoToSend

/** Where a photo stands: at the top of the page, or in the step that is open. */
enum class PhotoSpot { Top, Step }

/**
 * Why a photo was not taken.
 *
 * @property row the row that was open then: another step doesn't show it.
 * @property isTooMany the chapter is full; otherwise the phone can't read the photo.
 */
class PhotoRefusal(val spot: PhotoSpot, val row: OpenRow?, val isTooMany: Boolean)

/** The window of a photo. */
sealed interface PhotoWindow {
    val spot: PhotoSpot

    /** A photo picked a moment ago. @property step the step it is for, or null at the top of the page. */
    class New(override val spot: PhotoSpot, val step: OpenStep?, val sending: PhotoToSend) : PhotoWindow

    /** The words of a photo that is on the page. */
    class Words(override val spot: PhotoSpot, val alt: String) : PhotoWindow
}

/** The photos of [page]. */
@Stable
class LayoutPhotos(private val page: LayoutPage) {
    /** The open window, or null. */
    var window: PhotoWindow? by mutableStateOf(null)
        private set

    private var refusal: PhotoRefusal? by mutableStateOf(null)

    /** The spot the phone's photos were opened for. */
    private var wantedAt = PhotoSpot.Top

    /** The photo at [spot], or null. */
    fun at(spot: PhotoSpot): LayoutPhoto? = when (spot) {
        PhotoSpot.Top -> page.draft.photo
        PhotoSpot.Step -> (page.open as? OpenStep)?.photo
    }

    /** Why the last photo for [spot] was not taken, or null. */
    fun refusalAt(spot: PhotoSpot): PhotoRefusal? = refusal?.takeIf { it.spot == spot && (spot == PhotoSpot.Top || it.row === page.open) }

    /** The writer wants a photo at [spot]. @return false, with a reason in [refusalAt], when the chapter holds no more. */
    fun ask(spot: PhotoSpot): Boolean {
        wantedAt = spot
        val isTooMany = at(spot) == null && count >= MOST_PICTURES
        refusal = if (isTooMany) PhotoRefusal(spot, page.open, isTooMany = true) else null
        return !isTooMany
    }

    /** The writer picked [photo]; null when this phone can't read it. */
    fun picked(photo: PickedPicture?) {
        if (photo == null) {
            refusal = PhotoRefusal(wantedAt, page.open, isTooMany = false)
            return
        }
        val now = at(wantedAt)
        val step = (page.open as? OpenStep).takeIf { wantedAt == PhotoSpot.Step }
        window = PhotoWindow.New(wantedAt, step, PhotoToSend(photo, now?.alt.orEmpty(), isReplacing = now != null))
    }

    /** Opens the words of the photo at [spot]. */
    fun editWords(spot: PhotoSpot) {
        window = at(spot)?.let { PhotoWindow.Words(spot, it.alt) }
    }

    /** The photo of [sent] is in the account as [id]; it goes where it was meant for, also when its window was closed meanwhile. */
    fun arrived(sent: PhotoWindow.New, id: String, alt: String) {
        val photo = LayoutPhoto(id, alt)
        if (sent.step == null) put(sent.spot, photo) else sent.step.photo = photo
        if (window === sent) close()
    }

    /** The photo at [spot] has other words. */
    fun describe(spot: PhotoSpot, alt: String) {
        at(spot)?.let { put(spot, it.copy(alt = alt)) }
        close()
    }

    fun remove(spot: PhotoSpot) = put(spot, null)

    fun close() {
        window = null
    }

    private fun put(spot: PhotoSpot, photo: LayoutPhoto?) {
        refusal = null
        when (spot) {
            PhotoSpot.Top -> page.change(page.draft.with(photo = photo))
            PhotoSpot.Step -> (page.open as? OpenStep)?.photo = photo
        }
    }

    /** The photos of the chapter, the open step's as it is now. */
    private val count: Int
        get() {
            val open = page.open as? OpenStep
            val inSteps = page.draft.steps.withIndex().count { (index, step) ->
                step.photo != null && (open == null || open.isNew || open.index != index)
            }
            return inSteps + listOfNotNull(page.draft.photo, open?.photo).size
        }
}
