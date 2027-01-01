/*
 * Which of Apple's own symbols stands for each of our icons on iPhone and iPad (Robert, 1 Jan 2027).
 * Who calls it: SwiftUI, for the tabs, the iPad's menu and the buttons in Apple's bar.
 * What it calls next: nothing; iOS draws the symbol.
 *
 * Apple's licence allows its symbols only in apps for Apple's devices, never in an app icon or a logo.
 * So this list lives in the iPhone and iPad code alone: Android and the website have another set.
 */
package tech.ghemotoc.ui.platform

/** Our icon's name, and Apple's name for the symbol that means the same. */
private val symbols: Map<String, String> = mapOf(
    "home" to "house",
    "library" to "books.vertical",
    "write" to "pencil",
    "profile" to "person",
    "search" to "magnifyingglass",
    "messages" to "bubble.left.and.bubble.right",
    "people" to "person.2",
    "share" to "square.and.arrow.up",
    "more" to "ellipsis",
    "plus" to "plus",
    "flag" to "flag",
)

/** Apple's symbol for [icon], or null while there is none; then our own drawing is shown. */
fun appleSymbol(icon: String): String? = symbols[icon]
