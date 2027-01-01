/*
 * Finds the web addresses in a message from the team, so they can be pressed (S1-E16-69; the
 * website's src/features/team-messages/lib/splitLinks.ts, kept the same).
 * Who calls it: TeamMessageScreen. What it calls next: nothing. TeamMessageTest covers it.
 */
package tech.ghemotoc.ui.inbox

/** One piece of the message. */
data class MessagePart(val text: String, val isLink: Boolean)

/** An https address up to the next space, without the full stop or comma that ends the sentence. */
private val address = Regex("""https://[^\s<>"]*[^\s<>".,;:!?)]""")

/** Cuts [words] into plain words and addresses, in order; together they are the message again. */
fun splitLinks(words: String): List<MessagePart> = buildList {
    var end = 0
    address.findAll(words).forEach { found ->
        if (found.range.first > end) add(MessagePart(words.substring(end, found.range.first), isLink = false))
        add(MessagePart(found.value, isLink = true))
        end = found.range.last + 1
    }
    if (end < words.length) add(MessagePart(words.substring(end), isLink = false))
}
