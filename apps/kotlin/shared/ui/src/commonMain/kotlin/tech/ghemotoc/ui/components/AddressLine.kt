/*
 * Puts an email address on a line of its own inside a sentence, so it isn't broken in the middle
 * (S1-E16-21, design check of 23 Dec 2026).
 * Who calls it: the page that says an email went to a parent.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.components

/**
 * [sentence] with [address], and the mark right after it, between two line breaks. A phone then
 * breaks the address only when it is wider than the column.
 *
 * @return the sentence unchanged when there is no address in it.
 */
fun onOwnLine(address: String, sentence: String): String {
    val start = sentence.indexOf(address)
    if (address.isEmpty() || start < 0) return sentence
    // A full stop or a comma belongs to the address's line, not to the next one.
    val afterAddress = start + address.length
    val end = if (sentence.getOrNull(afterAddress) in setOf('.', ',')) afterAddress + 1 else afterAddress
    val lines = listOf(sentence.substring(0, start), sentence.substring(start, end), sentence.substring(end))
    return lines.map { it.trim() }.filter { it.isNotEmpty() }.joinToString("\n")
}
