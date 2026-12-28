/*
 * Letters and their marks on Android (S1-E16-32).
 * Who calls it: classicFileName(), through the expect functions in commonMain.
 * What it calls next: java.text.Normalizer.
 */
package tech.ghemotoc.ui.platform

import java.text.Normalizer

/** Every letter apart from its marks. */
actual fun String.decomposed(): String = Normalizer.normalize(this, Normalizer.Form.NFD)

/** Every letter together with its marks. */
actual fun String.composed(): String = Normalizer.normalize(this, Normalizer.Form.NFC)
