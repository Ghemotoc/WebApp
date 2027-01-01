/*
 * Icons on iPhone and iPad: Apple's own symbols (S1-E16-64).
 * Who calls it: components/AppIcon.kt.
 * What it calls next: appleSymbol() for the name, and UIKit, which draws the symbol. iOS gives it when
 * the app runs, so no file with Apple's drawings is ever in the app or in the repository.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.painter.BitmapPainter
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.toComposeImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Dp
import kotlin.math.min
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.useContents
import kotlinx.cinterop.usePinned
import org.jetbrains.skia.Image
import platform.CoreGraphics.CGRectMake
import platform.CoreGraphics.CGSizeMake
import platform.Foundation.NSData
import platform.UIKit.UIGraphicsImageRenderer
import platform.UIKit.UIGraphicsImageRendererFormat
import platform.UIKit.UIImage
import platform.UIKit.UIImagePNGRepresentation
import platform.UIKit.UIImageSymbolConfiguration
import platform.UIKit.UIImageSymbolWeight
import platform.UIKit.UIImageSymbolWeightRegular
import platform.UIKit.UIImageSymbolWeightSemibold
import platform.posix.memcpy
import tech.ghemotoc.ui.theme.GhemotocSize

/** Apple's letters, and so its symbols, fill about this part of the square an icon stands in. */
private const val PART_OF_THE_SQUARE = 0.85

/** The symbols drawn so far, so a long list doesn't draw the same arrow for each row. Only the main thread comes here. */
private val drawnSymbols = mutableMapOf<String, Painter?>()

/** Apple's symbol, or our own drawing where Apple has none or this iOS doesn't know it. */
@Composable
actual fun iconPicture(icon: ImageVector, size: Dp): Painter {
    val density = LocalDensity.current.density
    // Smaller than an icon beside a word, its lines are too thin to see (Sasha's icon rules).
    val weight = if (size < GhemotocSize.icon) UIImageSymbolWeightSemibold else UIImageSymbolWeightRegular
    val symbol = remember(icon.name, size, density) {
        appleSymbol(icon.name)?.let { name -> drawnSymbols.getOrPut("$name $size $density") { drawSymbol(name, size, density, weight) } }
    }
    return symbol ?: rememberVectorPainter(icon)
}

/**
 * Draws [name] in the middle of a square of [size], in black, for Icon to tint.
 *
 * @return null when this iOS has no such symbol.
 */
@OptIn(ExperimentalForeignApi::class)
private fun drawSymbol(name: String, size: Dp, density: Float, weight: UIImageSymbolWeight): Painter? {
    val side = size.value.toDouble()
    val look = UIImageSymbolConfiguration.configurationWithPointSize(side * PART_OF_THE_SQUARE, weight)
    val symbol = UIImage.systemImageNamed(name, look) ?: return null
    val (width, height) = symbol.size.useContents { width to height }
    // A wide symbol, such as two people, gets smaller until it fits.
    val scale = min(1.0, min(side / width, side / height))
    val (drawnWidth, drawnHeight) = width * scale to height * scale
    val format = UIGraphicsImageRendererFormat.defaultFormat().apply { this.scale = density.toDouble() }
    val picture = UIGraphicsImageRenderer(CGSizeMake(side, side), format).imageWithActions {
        symbol.drawInRect(CGRectMake((side - drawnWidth) / 2, (side - drawnHeight) / 2, drawnWidth, drawnHeight))
    }
    val bytes = UIImagePNGRepresentation(picture)?.toByteArray() ?: return null
    return BitmapPainter(Image.makeFromEncoded(bytes).toComposeImageBitmap())
}

/** The data as Kotlin's bytes. */
@OptIn(ExperimentalForeignApi::class)
private fun NSData.toByteArray(): ByteArray {
    val bytes = ByteArray(length.toInt())
    if (bytes.isNotEmpty()) bytes.usePinned { memcpy(it.addressOf(0), this.bytes, length) }
    return bytes
}
