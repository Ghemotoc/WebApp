/*
 * The two ways Unicode writes a letter with a mark: "é" as one character, or as "e" and its accent
 * (S1-E16-32; Unicode Standard Annex 15, forms NFC and NFD).
 * Who calls it: classicFileName().
 * What it calls next: androidMain and iosMain, one answer per platform.
 */
package tech.ghemotoc.ui.platform

/** Every letter apart from its marks (NFD). */
expect fun String.decomposed(): String

/** Every letter together with its marks (NFC). */
expect fun String.composed(): String
