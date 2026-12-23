/*
 * Reads which picture a chapter's text points at (APPS-PIC-1 port of src/lib/chapter-pictures.ts;
 * story S1-E3-09).
 * A chapter picture is written `![alt text](picture:<ID>)`. The file is never in the text: the ID
 * names an entry in ChapterAnswer.pictures. An image with any other address is never drawn.
 * Who calls it: the reader in :shared:ui, for each image in a chapter's text.
 * contracts/rule-cases/chapter-pictures.json holds the cases the website and this file both pass.
 */
package tech.ghemotoc.core.rules

/** The prefix of a picture's address in the text. */
private const val PICTURE_ADDRESS_PREFIX = "picture:"

/** A picture ID: a UUID in lower case, as the database writes it. */
private val pictureIdPattern = Regex("[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")

/** The ID inside a picture's [address], or null when it isn't a well-formed picture address. */
fun pictureIdFromAddress(address: String?): String? {
    if (address == null || !address.startsWith(PICTURE_ADDRESS_PREFIX)) return null
    return address.removePrefix(PICTURE_ADDRESS_PREFIX).takeIf { pictureIdPattern.matches(it) }
}
