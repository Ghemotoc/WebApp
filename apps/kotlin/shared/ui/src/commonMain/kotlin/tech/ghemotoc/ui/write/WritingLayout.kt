/*
 * The layouts the app's editor writes in, and what Enter means in each (S1-E16-43; LAYOUTS-2 and
 * LAYOUTS-3 on the website).
 * Who calls it: the editor's page, its rules and its format bar.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.write

/** The layouts written as one text. A recipe and a how-to are made of fields instead (ui/recipes). */
enum class WritingLayout(internal val code: String) {
    /** Paragraphs; Enter starts the next one. */
    Prose("prose"),

    /** Names, lines and stage directions, each a paragraph. */
    Play("play"),

    /** Every new line counts, and an empty line starts a stanza. */
    Poem("poem"),
}

/** The layout the database calls [code], or null for one that is written on the website. */
fun writingLayoutOf(code: String): WritingLayout? = WritingLayout.entries.find { it.code == code }
