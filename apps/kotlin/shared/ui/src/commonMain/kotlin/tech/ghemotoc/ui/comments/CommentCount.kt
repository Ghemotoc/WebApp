/*
 * How many comments a chapter has, for the chip at its end (S1-E16-36; boards B05 and B06).
 * Who calls it: ReaderViewModel keeps the counter; ChapterEnd shows the chip.
 * What it calls next: CommentRepository.page(), whose first page brings the count.
 *
 * The chapter itself comes without the count, so it is asked for when the chip comes into view,
 * and again when the reader is back from the comments. Opening a chapter costs no extra call.
 */
package tech.ghemotoc.ui.comments

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.components.LinkChip
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.comments__section__eyebrow
import tech.ghemotoc.ui.resources.reading__reader__endMeta__comments

/** What the chip knows. @property hasPage false when comments are off and there are none to read. */
data class CommentCount(val total: Int = 0, val hasPage: Boolean = true)

/** Counts the comments of [chapter]. */
class CommentCounter(
    private val scope: CoroutineScope,
    private val comments: CommentRepository,
    private val chapter: CommentedChapter,
) {
    private val currentCount = MutableStateFlow(CommentCount())

    /** The count; until it is read, or when it can't be, the chip has no number. */
    val count: StateFlow<CommentCount> = currentCount.asStateFlow()

    /** Asks for the count again. */
    fun read() {
        scope.launch {
            val answer = (comments.page(chapter, CommentOrder.Newest) as? DataResult.Success)?.value ?: return@launch
            currentCount.value = CommentCount(answer.total, hasPage = answer.isOn || answer.total > 0)
        }
    }
}

/** "41 comments", which opens them. */
@Composable
internal fun CommentsChip(counter: CommentCounter, onOpen: () -> Unit) {
    val count by counter.count.collectAsStateWithLifecycle()
    LifecycleResumeEffect(counter) {
        counter.read()
        onPauseOrDispose { }
    }
    if (!count.hasPage) return
    val words = if (count.total == 0) {
        stringResource(Res.string.comments__section__eyebrow)
    } else {
        pluralStringResource(Res.plurals.reading__reader__endMeta__comments, count.total, count.total)
    }
    LinkChip(words, onOpen)
}
