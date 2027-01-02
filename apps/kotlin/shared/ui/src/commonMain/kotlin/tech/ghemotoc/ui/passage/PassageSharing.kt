/*
 * Sharing a link to a passage (S1-E16-36; the website's S1-E4-11 and IDEAS-1d), and counting the share
 * of a whole chapter (S1-E16-119; S1-E4-05).
 * Who calls it: ReaderViewModel keeps it; ReaderScreen asks once a member opens a chapter.
 * What it calls next: quote_card_state(), which knows the writer's switch and the rating, and
 * record_passage_share() and record_chapter_share(), which count the share and never who shared. PassageSharingTest covers it.
 */
package tech.ghemotoc.ui.passage

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.QuoteCardStateRpc
import tech.ghemotoc.core.database.RecordChapterShareRpc
import tech.ghemotoc.core.database.RecordPassageShareRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.comments.CommentedChapter

/** What quote_card_state() says. @property allowed this reader may share the chapter's passages. */
@Serializable
private data class PassageSharingAnswer(val allowed: Boolean = false)

/** Passages of [chapter], and the chapter itself. */
class PassageSharing(private val scope: CoroutineScope, private val calls: DatabaseCalls, private val chapter: CommentedChapter) {
    private val currentIsAllowed = MutableStateFlow(false)

    /** Whether the passages may be shared; false until the database says so. */
    val isAllowed: StateFlow<Boolean> = currentIsAllowed.asStateFlow()

    /** Asks the database. When it can't be reached, Share isn't offered. */
    fun ask() {
        scope.launch {
            val answer = calls.call(
                QuoteCardStateRpc.NAME,
                QuoteCardStateRpc.Args(chapter.chapterCode, chapter.storySlug),
                QuoteCardStateRpc.Args.serializer(),
                PassageSharingAnswer.serializer().nullable,
            )
            currentIsAllowed.value = (answer as? DataResult.Success)?.value?.allowed == true
        }
    }

    /** The member opened the share menu for the whole chapter: one more in the writer's numbers. */
    fun chapterShared() {
        scope.launch {
            // The writer's number isn't worth a message when it can't be saved.
            calls.call(
                RecordChapterShareRpc.NAME,
                RecordChapterShareRpc.Args(chapter.chapterCode, chapter.storySlug),
                RecordChapterShareRpc.Args.serializer(),
                RecordChapterShareRpc.result,
            )
        }
    }

    /**
     * The link to the paragraph with the number [block], counted once.
     *
     * @param siteUrl the website's address.
     */
    fun linkTo(block: Int, siteUrl: String): String {
        scope.launch {
            // The writer's number isn't worth a message when it can't be saved.
            calls.call(
                RecordPassageShareRpc.NAME,
                RecordPassageShareRpc.Args(chapter.chapterCode, block.toDouble(), block.toDouble(), chapter.storySlug),
                RecordPassageShareRpc.Args.serializer(),
                RecordPassageShareRpc.result,
            )
        }
        return "$siteUrl/s/${chapter.storySlug}/${chapter.chapterCode}/p$block"
    }
}
