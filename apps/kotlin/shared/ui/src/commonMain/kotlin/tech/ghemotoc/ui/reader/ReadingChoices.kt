/*
 * How the reader wants the text: size, page colour and font (APPS-HUB-3; board B04).
 * Who calls it: ReaderScreen reads it, TextSheet changes it.
 * What it calls next: nothing. The choices last until the app closes; keeping them on the account,
 * as the website does (reading_settings), comes with the shared data layer.
 */
package tech.ghemotoc.ui.reader

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

/** The smallest and largest text, the website's range (readingSettings). */
val TEXT_SIZES = 14..28

/** The size the boards draw. The phone's own text size setting scales it further. */
const val USUAL_TEXT_SIZE = 20

/** The line is this much taller than its letters (34 for 20). */
private const val LINE_HEIGHT = 1.7f

/** The page behind the words. */
enum class PageColour { PAPER, WHITE, NIGHT }

/** The fonts the app carries for stories. */
enum class StoryFont { LITERATA, INTER }

/**
 * The choices.
 *
 * @property page null until the reader picks one: paper by day, night in the phone's dark mode.
 */
data class TextChoices(
    val size: Int = USUAL_TEXT_SIZE,
    val page: PageColour? = null,
    val font: StoryFont = StoryFont.LITERATA,
) {
    /** The line height for the size. */
    val lineHeight: Float get() = size * LINE_HEIGHT

    /** The page to draw. */
    fun shownPage(isPhoneDark: Boolean): PageColour = page ?: if (isPhoneDark) PageColour.NIGHT else PageColour.PAPER
}

/** Holds the choices for every chapter opened. */
class ReadingChoices {
    private val current = MutableStateFlow(TextChoices())

    /** What to draw with. */
    val choices: StateFlow<TextChoices> = current.asStateFlow()

    /** Changes a choice; a size outside the range stops at its end. */
    fun change(edit: (TextChoices) -> TextChoices) = current.update { before ->
        edit(before).let { it.copy(size = it.size.coerceIn(TEXT_SIZES)) }
    }

    companion object {
        /** One for the app: a choice made in one chapter holds in the next. */
        val shared = ReadingChoices()
    }
}
