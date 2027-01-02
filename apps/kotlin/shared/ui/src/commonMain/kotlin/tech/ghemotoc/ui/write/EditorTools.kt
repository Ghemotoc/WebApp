/*
 * The windows over the editor's page, and what they change in the account (S1-E16-43; boards D13 to
 * D15 and D25 to D25e of 28 Dec 2026).
 * Who calls it: ChapterEditorViewModel makes one for its chapter; the format bar and the menu open
 * windows with it, EditorWindows.kt draws them.
 * What it calls next: ChapterShaper for the layout, the kind and the cast, ChapterPictureRepository
 * for pictures, and ChapterEditorState for the words on the page.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.ImageBitmap
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.api.CastMember
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.data.ChapterPictureRepository
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.data.ChapterShaper
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.waitMinutes
import tech.ghemotoc.ui.pictures.PickedPicture
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__kind__failed
import tech.ghemotoc.ui.resources.editor__layout__failed
import tech.ghemotoc.ui.resources.editor__play__cast__problems__failed
import tech.ghemotoc.ui.resources.editor__poem__lineNumbersFailed

/** The longest alt text (chapter_max_alt in the database). */
internal const val LONGEST_ALT = 300

/** What stands over the page. */
sealed interface EditorWindow {
    /**
     * A footnote.
     * @property spot the one to change, or null for a new one at the cursor.
     * @property number the number readers see.
     */
    class Footnote(val spot: NoteSpot?, val number: Int) : EditorWindow

    /** A link for the selected words, or the one at the cursor. @property address where it goes now, or null. */
    class Link(val address: String?) : EditorWindow

    /** A photo picked a moment ago. @property replaced the picture whose place it takes, or null. */
    class NewPicture(val picked: PickedPicture, val replaced: EditorPart.Picture?) : EditorWindow

    /** The words of a picture that is in the chapter. */
    class AltText(val picture: EditorPart.Picture) : EditorWindow

    /** Prose, play, poem, recipe or how-to. */
    data object Layout : EditorWindow

    /** Chapter, prologue, epilogue and the rest. */
    data object Kind : EditorWindow

    /** The plan of the chapter (S1-E16-41). */
    data object Plan : EditorWindow

    /** The writing timer: a countdown or a stopwatch (S1-E16-82). */
    data object Timer : EditorWindow

    /** The characters of the play. */
    data object Cast : EditorWindow

    /**
     * One character. @property member the one to change, or null for a new one.
     * @property name what is in the name field first.
     * @property goesToCast true when it was opened from the cast, so closing goes back there.
     */
    class Character(val member: CastMember?, val name: String, val goesToCast: Boolean) : EditorWindow
}

/** What the page says for a moment. */
sealed interface EditorNotice {
    /** The chapter holds no more pictures. */
    data object TooManyPictures : EditorNotice

    /** The phone can't read the photo. */
    data object NotAPicture : EditorNotice

    /** The alignment stayed as it was. */
    data object AlignmentFailed : EditorNotice

    /** A character has a new name in [count] places of this chapter. */
    data class Renamed(val name: String, val count: Int) : EditorNotice
}

/** Why a picture isn't in the chapter yet. @property minutes how long to wait, when the account says so. */
data class PictureProblem(val problem: DataProblem, val minutes: Int?)

/**
 * The windows of one open chapter.
 *
 * @param scope outlives the screen while the phone turns.
 */
@Stable
class EditorTools(
    private val shaper: ChapterShaper,
    private val pictures: ChapterPictureRepository,
    private val scope: CoroutineScope,
) {
    /** Whether the cursor is on the page; the screen says so. */
    var isWriting: Boolean by mutableStateOf(false)

    /** The open window, or null. */
    var window: EditorWindow? by mutableStateOf(null)
        private set

    /** True while the account is asked to change something. */
    var isBusy: Boolean by mutableStateOf(false)
        private set

    /** What to say when the last change of the layout, the kind or the cast didn't reach the account; else null. */
    var failure: StringResource? by mutableStateOf(null)
        private set

    /** Why the photo in the window wasn't sent, or null. */
    var pictureProblem: PictureProblem? by mutableStateOf(null)
        private set

    /** What the page says for a moment, or null. */
    var notice: EditorNotice? by mutableStateOf(null)
        private set

    /** The pictures of the chapter as the account has them, by ID. */
    val pictureStates = mutableStateMapOf<String, PictureStateAnswer>()

    /** Whether the chapter can become a recipe or a how-to; read when the layouts open. */
    var offersRecipes: Boolean by mutableStateOf(false)
        private set

    /** The photos sent a moment ago, so they show without being downloaded. */
    val sentPictures = mutableStateMapOf<String, ImageBitmap>()

    /** The pictures already asked for. */
    private val askedFor = mutableSetOf<String>()

    /** Opens [next] over [page], which keeps its place; null for a page of fields, which has no cursor to keep. */
    fun open(next: EditorWindow, page: ChapterEditorState?) {
        if (window == null) page?.holdPlace(isWriting)
        show(next)
    }

    /** The footnote beside the cursor, or a new one there. */
    fun openFootnote(page: ChapterEditorState) {
        val spot = page.noteHere
        open(EditorWindow.Footnote(spot, spot?.number ?: page.nextNoteNumber), page)
    }

    /** Closes the window; the cursor goes back into the text. A character of the cast goes back to the cast. */
    fun close(page: ChapterEditorState?) {
        val closed = window
        if (closed is EditorWindow.Character && closed.goesToCast) return show(EditorWindow.Cast)
        show(null)
        page?.returnToText()
    }

    private fun show(next: EditorWindow?) {
        window = next
        failure = null
        pictureProblem = null
    }

    /** A photo's window opens or closes: what went wrong with the last one is over. */
    fun forgetPictureProblem() {
        pictureProblem = null
    }

    /** The page has said it. */
    fun noticeShown() {
        notice = null
    }

    /** The photos are about to open. @return false when the chapter holds no more; the page then says so. */
    fun canAddPicture(page: ChapterEditorState): Boolean {
        if (page.pictureCount >= MOST_PICTURES) {
            notice = EditorNotice.TooManyPictures
            return false
        }
        page.holdPlace(isWriting)
        return true
    }

    /** The writer picked a photo, or a file that is none. */
    fun picked(picture: PickedPicture?, replaced: EditorPart.Picture?, page: ChapterEditorState) {
        if (picture == null) {
            notice = EditorNotice.NotAPicture
            page.returnToText()
        } else {
            show(EditorWindow.NewPicture(picture, replaced))
        }
    }

    /** Sends the photo in the window and puts it in the text with its words. */
    fun sendPicture(chapter: ChapterPlace, page: ChapterEditorState, alt: String) {
        val open = window as? EditorWindow.NewPicture ?: return
        sendPhoto(chapter, open.picked) { id ->
            // The place first: the picture goes under the paragraph the writer was in.
            page.takePlaceBack()
            if (open.replaced == null) page.addPicture(id, alt) else page.changePicture(open.replaced, id, alt)
            if (window === open) close(page)
        }
    }

    /** Sends [picked] for [chapter]; goes on to [onSent] with its ID, else says why in [pictureProblem]. */
    fun sendPhoto(chapter: ChapterPlace, picked: PickedPicture, onSent: (String) -> Unit) = ask {
        pictureProblem = null
        when (val sent = pictures.send(chapter.id, picked.file)) {
            is DataResult.Failure -> pictureProblem = PictureProblem(sent.problem, waitMinutes(sent.hint))
            is DataResult.Success -> {
                sentPictures[sent.value] = picked.image
                onSent(sent.value)
            }
        }
    }

    /** Asks for the pictures of the chapter that aren't known yet. */
    fun readPictures(ids: List<String>) {
        val unknown = ids.filter { it !in askedFor && it !in sentPictures }
        if (unknown.isEmpty()) return
        askedFor += unknown
        scope.launch {
            when (val states = pictures.states(unknown)) {
                is DataResult.Success -> pictureStates += states.value
                is DataResult.Failure -> askedFor -= unknown.toSet()
            }
        }
    }

    /** Asks whether the chapter can become a recipe or a how-to. */
    suspend fun readLayouts() {
        offersRecipes = shaper.offersRecipes()
    }

    /** Gives the chapter in [now] another layout and closes the window. */
    fun setLayout(layout: String, now: String, page: ChapterEditorState?) {
        if (layout == now) return close(page)
        change(Res.string.editor__layout__failed, { shaper.setLayout(layout) }) { show(null) }
    }

    /** Makes the chapter another kind and closes the window. @param onChanged the list beside it is old. */
    fun setKind(kind: String, page: ChapterEditorState?, onChanged: () -> Unit) = change(Res.string.editor__kind__failed, { shaper.setKind(kind) }) {
        onChanged()
        close(page)
    }

    /** Line numbers for readers of a poem. */
    fun setLineNumbers(isOn: Boolean) = change(Res.string.editor__poem__lineNumbersFailed, { shaper.setLineNumbers(isOn) }) { }

    /** Center on the format bar of a poem: in the middle, or at the left again. */
    fun setAlignment(alignment: String) = ask {
        if (!shaper.setPoemAlignment(alignment)) notice = EditorNotice.AlignmentFailed
    }

    /**
     * Adds a character to the cast, or changes [old]; a new name also goes into this chapter's lines.
     * A character added while its name is being typed goes into the text.
     */
    fun saveCharacter(chapter: ChapterPlace, page: ChapterEditorState, old: CastMember?, member: CastMember) {
        val open = window as? EditorWindow.Character ?: return
        val cast = if (old == null) chapter.cast + member else chapter.cast.map { if (it == old) member else it }
        change(Res.string.editor__play__cast__problems__failed, { shaper.setCast(cast) }) {
            if (old != null && old.name != member.name) {
                val count = page.renameCharacter(old.name, member.name)
                if (count > 0) notice = EditorNotice.Renamed(member.name, count)
            }
            if (old == null && !open.goesToCast) {
                page.takePlaceBack()
                page.putName(member.name)
            }
            close(page)
        }
    }

    /** Takes a character off the cast; the lines in the text stay. */
    fun removeCharacter(chapter: ChapterPlace, page: ChapterEditorState, member: CastMember) =
        change(Res.string.editor__play__cast__problems__failed, { shaper.setCast(chapter.cast - member) }) { close(page) }

    /** Asks the account for one change; goes on to [onDone] when it was made, else says [failureWords]. */
    private fun change(failureWords: StringResource, work: suspend () -> Boolean, onDone: () -> Unit) = ask {
        failure = null
        if (work()) onDone() else failure = failureWords
    }

    /** One question at a time: a second tap waits for nothing and does nothing. */
    private fun ask(work: suspend () -> Unit) {
        if (isBusy) return
        isBusy = true
        scope.launch {
            try {
                work()
            } finally {
                isBusy = false
            }
        }
    }
}
