/*
 * The Story Atlas as one file: the parts the writer picked, of one book or of a whole series
 * (S1-E16-41; board W01; the website's src/features/atlas/lib/atlasPdfPlan.ts).
 *
 * The story in a few lines always stands first. The user ID stays out, because the file may go to
 * an editor. In a series every heading names its book, and what the books share is printed once, in
 * the first book that has it.
 * Who calls it: AtlasDownloadMaker.
 * What it calls next: planPart().
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.data.AtlasBook
import tech.ghemotoc.data.AtlasBooks
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.dataExport__plan__empty
import tech.ghemotoc.ui.resources.dataExport__plan__title
import tech.ghemotoc.ui.resources.dataExport__word__byLine

/** A part the writer can pick, as the window names it. */
enum class AtlasPart { CAST, WORLD, IDEAS, STORYLINE, CHAPTER_PLANS, MARKETING }

/**
 * What the writer picked.
 *
 * @property hasPictures the pictures of characters; without them their initials stand there.
 * @property hasPrivate what the writer marked as private.
 */
data class AtlasChoice(val parts: Set<AtlasPart>, val hasPictures: Boolean, val hasPrivate: Boolean)

/** The plan's parts behind [AtlasChoice.parts]. */
private fun planPartsOf(choice: AtlasChoice): List<PlanPart> {
    val picked = choice.parts.flatMap { part ->
        when (part) {
            AtlasPart.CAST -> listOf(PlanPart.CHARACTERS, PlanPart.RELATIONSHIPS)
            AtlasPart.WORLD -> listOf(PlanPart.WORLD)
            AtlasPart.IDEAS -> listOf(PlanPart.NOTES)
            AtlasPart.STORYLINE -> listOf(PlanPart.STORYLINE)
            AtlasPart.CHAPTER_PLANS -> listOf(PlanPart.CHAPTER_PLANS)
            AtlasPart.MARKETING -> listOf(PlanPart.MARKETING)
        }
    }
    return PlanPart.entries.filter { it == PlanPart.GLANCE || it in picked }
}

/** Puts [books] in one file. */
suspend fun atlasFile(books: AtlasBooks, writerName: String, choice: AtlasChoice, words: FileWords): OwnFile {
    val printed = mutableSetOf<String>()
    val isSeries = books.books.size > 1
    val title = books.seriesName?.takeIf { isSeries } ?: books.books.first().title
    return OwnFile(
        title = words.text(Res.string.dataExport__plan__title, title),
        writerName = writerName,
        byLine = words.text(Res.string.dataExport__word__byLine, writerName),
        details = emptyList(),
        languageCode = books.books.first().languageCode,
        changedAt = books.books.maxOf { book -> book.tables.stories.maxOfOrNull { it.updatedAt }.orEmpty() },
        parts = books.books.flatMap { book -> bookParts(book, choice, printed, isSeries, words) },
        note = words.text(Res.string.dataExport__plan__empty),
    )
}

/** One book's parts; [printed] holds what the books before it already show, and gains this one's. */
private suspend fun bookParts(
    book: AtlasBook,
    choice: AtlasChoice,
    printed: MutableSet<String>,
    isSeries: Boolean,
    words: FileWords,
): List<OwnPart> {
    // Step 1: the book's plan, without what is private when the writer leaves that out.
    val whole = book.tables.planOf(book.id).let { if (choice.hasPrivate) it else it.withoutPrivate() }
    // Step 2: what an earlier book printed isn't listed again, but its names still are.
    val fresh = whole.copy(
        characters = whole.characters.filter { printed.add(it.id) },
        relationships = whole.relationships.filter { printed.add(it.id) },
        entries = whole.entries.filter { printed.add(it.id) },
        notes = whole.notes.filter { printed.add(it.id) },
    )
    val entries = PlanEntries(fresh, words, words.mediaFor(cards = emptyList()), cast = whole)
    // Step 3: the picked parts, under the book's name in a series.
    return planPartsOf(choice).mapNotNull { planPart(it, entries, words) }
        .map { if (isSeries) it.copy(heading = "${book.title}: ${it.heading}") else it }
}
