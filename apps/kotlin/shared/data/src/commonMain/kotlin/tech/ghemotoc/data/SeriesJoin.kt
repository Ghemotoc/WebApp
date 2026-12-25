/*
 * What a book brings when it joins a series, and the rules for putting it together (S1-E16-28;
 * src/features/atlas/lib/seriesJoin.ts on the website).
 * Who calls it: SeriesRepository and the join pages.
 * What it calls next: nothing.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/** The kinds of item, as the database names them. */
object JoinKind {
    const val CHARACTER = "character"
    const val ENTRY = "entry"
    const val IDEA = "idea"
}

/** The start of a line's key when it comes from a character's sheet. */
const val SHEET_LINE = "sheet."

/** A sheet's lines in the order the website shows them. */
val sheetOrder: List<String> = listOf(
    "summary",
    "also_known_as", "species", "pronouns", "age_or_born", "life_status", "occupation", "origin",
    "appearance", "distinguishing_marks", "voice",
    "personality", "wants", "needs", "fear_or_wound", "secrets", "values_and_code",
    "backstory", "arc", "key_lines", "notes",
)

/** One side of two items with the same name: a character has a role and a sheet, an entry text and tags. */
@Serializable
data class JoinSide(
    val id: String,
    val name: String,
    val role: String? = null,
    val sheet: Map<String, String?>? = null,
    val body: String? = null,
    val tags: List<String>? = null,
    @SerialName("book_number") val bookNumber: Int? = null,
)

/** Two items with the same name: one from the book, one already in the series. */
@Serializable
data class JoinPair(
    val kind: String,
    @SerialName("book_item") val bookItem: JoinSide,
    @SerialName("series_item") val seriesItem: JoinSide,
)

/** Another item of the book. @property name an idea has its text here. */
@Serializable
data class JoinItem(val kind: String, val id: String, val name: String)

@Serializable
data class JoinSeries(val slug: String, val name: String)

@Serializable
data class JoinBook(val slug: String, val title: String, val number: Int)

/** Everything a book brings. */
@Serializable
data class SeriesJoin(
    val series: JoinSeries,
    val book: JoinBook,
    @SerialName("same_name") val sameName: List<JoinPair> = emptyList(),
    val others: List<JoinItem> = emptyList(),
) {
    /** False when there is nothing to choose about. */
    val bringsAnything: Boolean get() = sameName.isNotEmpty() || others.isNotEmpty()
}

/** What the writer chose for two items with the same name. */
sealed interface PairAnswer {
    val pair: JoinPair

    /** One item stays. @property bookPicks the keys of the lines to take from the book where both differ. */
    data class Merge(override val pair: JoinPair, val bookPicks: Set<String> = emptySet()) : PairAnswer

    /** Both stay; the book's gets [newName]. */
    data class KeepBoth(override val pair: JoinPair, val newName: String) : PairAnswer

    /** The series' one stays; what the book had becomes a note with [noteText]. */
    data class UseSeries(override val pair: JoinPair, val noteText: String) : PairAnswer
}

/** Whether an item moves to the series or stays in the book. */
data class OtherAnswer(val item: JoinItem, val isMoving: Boolean)

/** Every choice about one book. */
data class SeriesChoices(val pairs: List<PairAnswer>, val others: List<OtherAnswer>)

/** One line of two items side by side. @property key "role", "body", "tags" or "sheet.<field>". */
data class JoinLine(val key: String, val seriesValue: String, val bookValue: String) {
    /** True when both say something and it isn't the same. */
    val differs: Boolean get() = seriesValue.isNotEmpty() && bookValue.isNotEmpty() && seriesValue != bookValue
}

/** The lines of [pair], in the sheet's order, without those empty on both sides. */
fun linesOf(pair: JoinPair): List<JoinLine> {
    val lines = if (pair.kind == JoinKind.ENTRY) {
        listOf(lineOf("body", pair) { it.body }, lineOf("tags", pair) { it.tags.orEmpty().joinToString(", ") })
    } else {
        listOf(lineOf("role", pair) { it.role }) + sheetOrder.map { field -> lineOf(SHEET_LINE + field, pair) { it.sheet?.get(field) } }
    }
    return lines.filter { it.seriesValue.isNotEmpty() || it.bookValue.isNotEmpty() }
}

private fun lineOf(key: String, pair: JoinPair, valueOf: (JoinSide) -> String?): JoinLine =
    JoinLine(key, valueOf(pair.seriesItem).orEmpty().trim(), valueOf(pair.bookItem).orEmpty().trim())

/**
 * The lines Merge takes from the book: those the writer picked, and those only the book has. The
 * database keeps the series' value of every other line.
 */
fun mergePicks(lines: List<JoinLine>, bookPicks: Set<String>): List<String> =
    lines.filter { it.key in bookPicks || (it.seriesValue.isEmpty() && it.bookValue.isNotEmpty()) }.map { it.key }

/** Where the page starts: characters and entries move, a note stays with its book. */
fun startingAnswer(item: JoinItem): OtherAnswer = OtherAnswer(item, isMoving = item.kind != JoinKind.IDEA)
