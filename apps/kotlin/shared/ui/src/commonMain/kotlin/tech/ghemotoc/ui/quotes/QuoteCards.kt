/*
 * The rules of a quote card and the questions to the database about it (S1-E16-39; the website's
 * src/features/sharing: S1-E4-07).
 *
 * The card is drawn on the phone and never sent to us: the database only learns that this reader
 * made one from this chapter, because each chapter gives one.
 * Who calls it: QuoteCardWindow.
 * What it calls next: quote_card_state() and make_quote_card().
 */
package tech.ghemotoc.ui.quotes

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.MakeQuoteCardRpc
import tech.ghemotoc.core.database.QuoteCardStateRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call

/** The longest passage a card takes, in characters as a reader counts them. */
const val LONGEST_QUOTE = 280

/** The marks a writer can open speech with; such a passage gets no second pair around it. */
private const val OPENING_MARKS = "\"'“”„«»‘’‹›「『"

/**
 * What a card is made from.
 *
 * @property passage the words the reader chose; a poem keeps its lines.
 * @property writer the classic author, the pen name or the username.
 * @property link the chapter's address on the website.
 */
data class QuotedChapter(
    val storySlug: String,
    val chapterCode: String,
    val storyTitle: String,
    val languageCode: String,
    val writer: String,
    val link: String,
    val passage: String,
)

/** The four colors of a card (board X14). */
enum class QuoteColor { PINK, SKY, YELLOW, LILAC }

/** Why there is no card. */
enum class QuoteRefusal { ALREADY_MADE, SWITCHED_OFF, NOT_FOUND, TOO_MANY, FAILED }

/** The answer of quote_card_state(). */
@Serializable
private data class QuoteCardStateAnswer(@SerialName("already_made") val isAlreadyMade: Boolean = false)

/** The answer of make_quote_card(): "ok", "already_made", "switched_off" or "not_found". */
@Serializable
private data class MakeQuoteCardAnswer(val outcome: String)

/** How long a passage is: a letter that takes two Kotlin characters, such as an emoji, counts once. */
fun quoteLength(passage: String): Int = passage.count { !it.isLowSurrogate() }

/** Whether the card puts quotation marks around the passage: not when it starts with its own. */
fun needsQuotationMarks(passage: String): Boolean = passage.firstOrNull()?.let { it !in OPENING_MARKS } ?: false

/** Asks and tells the database about the cards of one reader. */
class QuoteCardRepository(private val calls: DatabaseCalls) {
    /** Whether the reader made a card from this chapter before. No answer counts as no: [record] decides. */
    suspend fun isAlreadyMade(storySlug: String, chapterCode: String): Boolean {
        val answer = calls.call(
            QuoteCardStateRpc.NAME,
            QuoteCardStateRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
            QuoteCardStateRpc.Args.serializer(),
            QuoteCardStateAnswer.serializer(),
        )
        return answer is DataResult.Success && answer.value.isAlreadyMade
    }

    /**
     * Writes down that the reader makes a card from this chapter, before it is shared or saved.
     *
     * @return null when they may, or why not.
     */
    suspend fun record(storySlug: String, chapterCode: String): QuoteRefusal? {
        val answer = calls.call(
            MakeQuoteCardRpc.NAME,
            MakeQuoteCardRpc.Args(chapterCode = chapterCode, storySlug = storySlug),
            MakeQuoteCardRpc.Args.serializer(),
            MakeQuoteCardAnswer.serializer(),
        )
        return when (answer) {
            is DataResult.Failure -> if (answer.problem == DataProblem.TooMany) QuoteRefusal.TOO_MANY else QuoteRefusal.FAILED
            is DataResult.Success -> refusalFor(answer.value.outcome)
        }
    }
}

/** Reads the outcome of make_quote_card(). */
private fun refusalFor(outcome: String): QuoteRefusal? = when (outcome) {
    "ok" -> null
    "already_made" -> QuoteRefusal.ALREADY_MADE
    "switched_off" -> QuoteRefusal.SWITCHED_OFF
    else -> QuoteRefusal.NOT_FOUND
}
