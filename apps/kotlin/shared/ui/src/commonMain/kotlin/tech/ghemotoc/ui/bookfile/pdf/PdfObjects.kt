/*
 * Reads the parts of a finished PDF that PdfFinish.kt has to change (S1-E16-32): its list of pages
 * and its first object. It knows the plain form that Android's and Apple's PDF makers write, with
 * a table of addresses at the end, and says so when a file has another form.
 * Who calls it: PdfFinish.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.bookfile.pdf

import okio.IOException

/** How much of the file's end holds the address of its table. */
private const val END_LENGTH = 1024

/** The length of "obj" and of one mark such as "<<". */
private const val OBJ_LENGTH = 3
private const val MARK_LENGTH = 2

/** A PDF as text, one letter for each byte. */
internal class PdfObjects(private val bytes: ByteArray) {
    /** The address of each object, by its number. */
    private val addresses = mutableMapOf<Int, Int>()

    /** Where the file's own table starts. */
    val tableAddress: Int

    /** The number of the first object that is still free. */
    val nextNumber: Int

    /** The object everything hangs from, and the one with the title and the dates, if there is one. */
    val rootNumber: Int
    val infoNumber: Int?

    init {
        val end = text(maxOf(0, bytes.size - END_LENGTH), bytes.size)
        tableAddress = numberAfter(end, "startxref") ?: unknownForm()
        val trailer = readTable(tableAddress)
        nextNumber = numberAfter(trailer, "/Size") ?: unknownForm()
        rootNumber = numberAfter(trailer, "/Root") ?: unknownForm()
        infoNumber = numberAfter(trailer, "/Info")
    }

    /** The pages' object numbers, in the order of the book. */
    fun pageNumbers(): List<Int> {
        val pages = mutableListOf<Int>()
        // The pages hang in a tree, so a branch puts its own children in its place.
        val waiting = ArrayDeque(listOf(numberAfter(dictionary(rootNumber), "/Pages") ?: unknownForm()))
        while (waiting.isNotEmpty()) {
            val number = waiting.removeFirst()
            val children = childrenOf(dictionary(number))
            if (children == null) pages += number else waiting.addAll(0, children)
        }
        return pages
    }

    /** An object's dictionary, from its "<<" to its ">>". */
    fun dictionary(number: Int): String = rangeOf(number).let { text(it.first, it.last + 1) }

    /** Where an object's dictionary stands in the file. */
    fun rangeOf(number: Int): IntRange {
        val address = addresses[number] ?: unknownForm()
        val start = indexOf("obj", address) + OBJ_LENGTH
        val opening = indexOf("<<", start)
        return opening..<endOfDictionary(opening)
    }

    /** Reads the table at [address] and answers what follows it: the trailer. */
    private fun readTable(address: Int): String {
        val table = text(address, bytes.size)
        val trailerStart = table.indexOf("trailer")
        if (!table.startsWith("xref") || trailerStart < 0) unknownForm()
        var next = 0
        for (line in table.substring(0, trailerStart).lineSequence().drop(1)) {
            val words = line.trim().split(' ')
            when (words.size) {
                // "0 53": the next lines are the objects from number 0.
                2 -> next = words[0].toIntOrNull() ?: unknownForm()
                // "0000000015 00000 n": where one object stands; "f" marks a free number.
                3 -> {
                    if (words[2] == "n") addresses[next] = words[0].toIntOrNull() ?: unknownForm()
                    next++
                }
            }
        }
        val trailer = table.substring(trailerStart)
        // A file that was changed before has a second table, which these makers never write.
        if ("/Prev" in trailer) unknownForm()
        return trailer
    }

    /** The end of the dictionary that starts at [opening], past the ones inside it and its texts. */
    private fun endOfDictionary(opening: Int): Int {
        var depth = 0
        var index = opening
        while (index < bytes.size - 1) {
            val pair = text(index, index + MARK_LENGTH)
            index += when {
                pair == "<<" -> MARK_LENGTH.also { depth++ }
                pair == ">>" -> MARK_LENGTH.also { depth-- }
                pair[0] == '(' -> endOfText(index) - index
                // "<FEFF…>": its last ">" must not count as half of a ">>".
                pair[0] == '<' -> indexOf(">", index) + 1 - index
                else -> 1
            }
            if (depth == 0) return index
        }
        unknownForm()
    }

    /** The end of the text in brackets that starts at [opening]. */
    private fun endOfText(opening: Int): Int {
        var depth = 0
        var index = opening
        while (index < bytes.size) {
            when (bytes[index].toInt().toChar()) {
                // The letter after a backslash is only a letter.
                '\\' -> index++
                '(' -> depth++
                ')' -> depth--
            }
            index++
            if (depth == 0) return index
        }
        unknownForm()
    }

    /** The place of a word at or after [from]. */
    private fun indexOf(word: String, from: Int): Int {
        val letters = word.encodeToByteArray()
        val found = (from..bytes.size - letters.size).firstOrNull { start ->
            letters.indices.all { bytes[start + it] == letters[it] }
        }
        return found ?: unknownForm()
    }

    private fun text(from: Int, to: Int): String =
        CharArray(to - from) { (bytes[from + it].toInt() and BYTE_MASK).toChar() }.concatToString()
}

/** A byte's eight bits. */
private const val BYTE_MASK = 0xFF

/** The number after a word: "/Root 48 0 R" gives 48. */
internal fun numberAfter(text: String, word: String): Int? =
    Regex("${Regex.escape(word)}\\s+(\\d+)").find(text)?.groupValues?.get(1)?.toIntOrNull()

/** The numbers in "/Kids [1 0 R 4 0 R]", or null for a page, which has none. */
private fun childrenOf(dictionary: String): List<Int>? {
    val children = Regex("/Kids\\s*\\[([^\\]]*)]").find(dictionary) ?: return null
    return Regex("(\\d+)\\s+\\d+\\s+R").findAll(children.groupValues[1]).map { it.groupValues[1].toInt() }.toList()
}

/** No file is better than one with broken pages or with the day of the download in it. */
internal fun unknownForm(): Nothing = throw IOException("The phone wrote a PDF of an unknown form.")
