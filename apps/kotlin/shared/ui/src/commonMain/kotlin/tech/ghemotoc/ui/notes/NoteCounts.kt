/*
 * How many notes each paragraph of a chapter has (S1-E16-36; board B02; the website's
 * src/features/reading/api/paragraphComments.ts). A note is a comment on one paragraph, or on
 * words the reader chose in it.
 * Who calls it: ReaderViewModel keeps the counter; ReaderPage draws the numbers.
 * What it calls next: paragraph_comment_counts(), which leaves out whoever this reader blocked.
 * NotePlacesTest covers the counter.
 */
package tech.ghemotoc.ui.notes

import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.ParagraphCommentCountsRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.comments.CommentedChapter

/** One paragraph's number. @property block the paragraph, from 1. */
@Serializable
data class NoteCount(val block: Int, val count: Int)

/** Words readers chose that are still in the text; the reader underlines them. */
@Serializable
data class NotedWords(val block: Int, val quote: String)

/** What paragraph_comment_counts() says. @property answered the paragraphs the writer answered on. */
@Serializable
data class NoteCountsAnswer(
    @SerialName("comments_enabled") val isOn: Boolean = false,
    val paragraphs: List<NoteCount> = emptyList(),
    val parts: List<NotedWords> = emptyList(),
    val answered: List<Int> = emptyList(),
)

/** The notes of the part of the text at one place. */
data class PartNotes(val block: Int, val count: Int = 0, val isAnswered: Boolean = false, val words: List<String> = emptyList())

/**
 * The notes beside a chapter's text.
 *
 * @property blocks the paragraph number of each part of the text, in order.
 */
class ChapterNotes(private val blocks: List<Int> = emptyList(), private val answer: NoteCountsAnswer = NoteCountsAnswer()) {
    private val counts = answer.paragraphs.associate { it.block to it.count }

    /** The paragraph number of the part at [index], or null until it is known. A link to it needs no notes. */
    fun blockAt(index: Int): Int? = blocks.getOrNull(index)

    /** The notes of the part at [index], or null where nobody can leave one. */
    fun at(index: Int): PartNotes? {
        if (!answer.isOn) return null
        val block = blockAt(index) ?: return null
        return PartNotes(block, counts[block] ?: 0, block in answer.answered, answer.parts.filter { it.block == block }.map { it.quote })
    }
}

/** Counts the notes of [chapter]. */
class NoteCounter(
    private val scope: CoroutineScope,
    private val calls: DatabaseCalls,
    private val chapter: CommentedChapter,
    private val reading: CoroutineDispatcher = Dispatchers.Default,
) {
    private val currentNotes = MutableStateFlow(ChapterNotes())

    /** The numbers. Until they are read, or when they can't be, the text stands alone. */
    val notes: StateFlow<ChapterNotes> = currentNotes.asStateFlow()

    /** Asks for the numbers again. @param markdown the chapter as stored, to find its paragraphs. */
    fun read(markdown: String) {
        scope.launch {
            val answer = calls.call(
                ParagraphCommentCountsRpc.NAME,
                ParagraphCommentCountsRpc.Args(chapter.chapterCode, chapter.storySlug),
                ParagraphCommentCountsRpc.Args.serializer(),
                NoteCountsAnswer.serializer().nullable,
            )
            val counts = (answer as? DataResult.Success)?.value ?: return@launch
            // A long chapter takes a moment to cut, so that happens beside the screen's own work.
            val blocks = withContext(reading) { partBlocks(markdown) }
            currentNotes.value = ChapterNotes(blocks, counts)
        }
    }
}
