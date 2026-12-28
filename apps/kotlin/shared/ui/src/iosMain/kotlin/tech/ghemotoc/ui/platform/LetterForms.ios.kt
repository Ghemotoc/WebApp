/*
 * Letters and their marks on an iPhone (S1-E16-32).
 * Who calls it: classicFileName(), through the expect functions in commonMain.
 * What it calls next: Foundation's NSString.
 */
@file:Suppress("CAST_NEVER_SUCCEEDS") // A Kotlin String is an NSString on an iPhone; the compiler can't tell.

package tech.ghemotoc.ui.platform

import platform.Foundation.NSString
import platform.Foundation.decomposedStringWithCanonicalMapping
import platform.Foundation.precomposedStringWithCanonicalMapping

/** Every letter apart from its marks. */
actual fun String.decomposed(): String = (this as NSString).decomposedStringWithCanonicalMapping

/** Every letter together with its marks. */
actual fun String.composed(): String = (this as NSString).precomposedStringWithCanonicalMapping
