/*
 * Which of Apple's own symbols stands for each of our icons on iPhone and iPad (Robert, 1 Jan 2027).
 * Who calls it: SwiftUI, for the tabs, the iPad's menu and the buttons in Apple's bar, and
 * IconPicture.ios.kt for the shared pages.
 * What it calls next: nothing; iOS draws the symbol. The names are in Sasha's icon table of 1 Jan 2027.
 *
 * Apple's licence allows its symbols only in apps for Apple's devices, never in an app icon or a logo.
 * So this list lives in the iPhone and iPad code alone: Android and the website have another set.
 */
package tech.ghemotoc.ui.platform

/** Our icon's name, and Apple's name for the symbol that means the same. */
private val symbols: Map<String, String> = mapOf(
    "home" to "house",
    "library" to "books.vertical",
    "write" to "square.and.pencil",
    "profile" to "person",
    "search" to "magnifyingglass",
    "messages" to "message",
    "people" to "person.2",
    "settings" to "gearshape",
    "logOut" to "rectangle.portrait.and.arrow.right",
    "logIn" to "person.crop.circle",
    "chevronDown" to "chevron.down",
    "chevronRight" to "chevron.right",
    "share" to "square.and.arrow.up",
    "more" to "ellipsis",
    "plus" to "plus",
    "flag" to "flag",
)

/** Apple's symbol for [icon], or null while there is none; then our own drawing is shown. */
fun appleSymbol(icon: String): String? = symbols[icon]
