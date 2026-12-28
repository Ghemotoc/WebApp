/*
 * A PDF paragraph as Core Text wants it: its words with their looks on top, and the book's fonts
 * (S1-E16-32).
 * Who calls it: AppleLines.kt and PdfPaper.ios.kt.
 * What it calls next: Core Foundation's attributed strings and Core Text's fonts.
 */
@file:OptIn(ExperimentalForeignApi::class)

package tech.ghemotoc.ui.bookfile.pdf

import androidx.compose.ui.graphics.Color
import kotlinx.cinterop.CPointer
import kotlinx.cinterop.CPointed
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.alloc
import kotlinx.cinterop.memScoped
import kotlinx.cinterop.ptr
import kotlinx.cinterop.refTo
import kotlinx.cinterop.reinterpret
import kotlinx.cinterop.toCValues
import kotlinx.cinterop.convert
import kotlinx.cinterop.sizeOf
import kotlinx.cinterop.value
import platform.CoreFoundation.CFAttributedStringCreateMutable
import platform.CoreFoundation.CFAttributedStringRef
import platform.CoreFoundation.CFAttributedStringReplaceString
import platform.CoreFoundation.CFAttributedStringSetAttribute
import platform.CoreFoundation.CFDataCreate
import platform.CoreFoundation.CFMutableAttributedStringRef
import platform.CoreFoundation.CFNumberCreate
import platform.CoreFoundation.CFRangeMake
import platform.CoreFoundation.CFRelease
import platform.CoreFoundation.CFStringRef
import platform.CoreFoundation.kCFNumberDoubleType
import platform.CoreGraphics.CGColorCreateSRGB
import platform.CoreText.CTFontCopyPostScriptName
import platform.CoreText.CTFontCreateForString
import platform.CoreText.CTFontCreateWithFontDescriptor
import platform.CoreText.CTFontDescriptorRef
import platform.CoreText.CTFontManagerCreateFontDescriptorFromData
import platform.CoreText.CTFontRef
import platform.CoreText.CTParagraphStyleCreate
import platform.CoreText.CTParagraphStyleSetting
import platform.CoreText.kCTBaselineOffsetAttributeName
import platform.CoreText.kCTFontAttributeName
import platform.CoreText.kCTForegroundColorAttributeName
import platform.CoreText.kCTLanguageAttributeName
import platform.CoreText.kCTParagraphStyleAttributeName
import platform.CoreText.kCTParagraphStyleSpecifierBaseWritingDirection
import platform.CoreText.kCTWritingDirectionLeftToRight
import platform.CoreText.kCTWritingDirectionRightToLeft
import platform.Foundation.CFBridgingRelease
import platform.Foundation.CFBridgingRetain
import platform.Foundation.NSString
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.theme.GhemotocLightColors

/** Words that open an address. */
internal class AppleLink(val start: Int, val end: Int, val address: String)

/** A paragraph's words with their looks. Whoever asks for it gives [words] back with CFRelease(). */
internal class AppleText(val words: CFAttributedStringRef, val length: Int, val links: List<AppleLink>)

/** The font Apple draws boxes with when no font has a letter. */
private const val BOX_FONT = "LastResort"

/** Literata's three files. Core Text takes a letter they don't have from the phone's own fonts. */
internal class BookAppleFonts(fonts: PdfFonts) {
    private val regular = descriptorOf(fonts.regular)
    private val semibold = descriptorOf(fonts.semibold)
    private val italic = descriptorOf(fonts.italic)

    /** Fonts made before, by file and size: a book asks for the same few again and again. */
    private val made = mutableMapOf<Pair<CTFontDescriptorRef, Float>, CTFontRef>()

    /** The family has no bold italic, so bold wins, as on the website. */
    fun fontFor(isBold: Boolean, isItalic: Boolean, size: Float): CTFontRef {
        val file = when {
            isBold -> semibold
            isItalic -> italic
            else -> regular
        }
        return made.getOrPut(file to size) { checkNotNull(CTFontCreateWithFontDescriptor(file, size.toDouble(), null)) }
    }

    /** Whether any font of the phone has a letter. */
    fun hasLetter(letter: String): Boolean {
        val words = coreString(letter)
        val found = CTFontCreateForString(fontFor(isBold = false, isItalic = false, size = BODY_SIZE), words, CFRangeMake(0, letter.length.toLong()))
        CFRelease(words)
        val name = CFBridgingRelease(found?.let { CTFontCopyPostScriptName(it) }) as? String
        found?.let { CFRelease(it) }
        return name != null && !name.contains(BOX_FONT)
    }

    fun close() {
        made.values.forEach { CFRelease(it) }
        listOf(regular, semibold, italic).forEach { CFRelease(it) }
    }
}

private fun descriptorOf(font: ByteArray): CTFontDescriptorRef {
    val data = CFDataCreate(null, font.toUByteArray().refTo(0), font.size.toLong())
    try {
        return checkNotNull(CTFontManagerCreateFontDescriptorFromData(data)) { "The phone can't read the book's font." }
    } finally {
        data?.let { CFRelease(it) }
    }
}

/** A text for Core Foundation; whoever asks for it gives it back with CFRelease(). */
@Suppress("CAST_NEVER_SUCCEEDS")
private fun coreString(text: String): CFStringRef = checkNotNull(CFBridgingRetain(text as NSString)).reinterpret()

/** Puts the runs of a paragraph one after another, each with its look. */
internal fun appleText(text: PdfText, fonts: BookAppleFonts): AppleText {
    val words = checkNotNull(CFAttributedStringCreateMutable(null, 0))
    val links = mutableListOf<AppleLink>()
    var length = 0
    for (run in text.runs) {
        val clean = cleanForPdf(run.text)
        if (clean.isEmpty()) continue
        val part = coreString(clean)
        CFAttributedStringReplaceString(words, CFRangeMake(length.toLong(), 0), part)
        CFRelease(part)
        addLook(words, length, clean.length, run, text, fonts)
        run.link?.let { links += AppleLink(length, length + clean.length, it) }
        length += clean.length
    }
    if (length > 0) addParagraphLook(words, length, text.language)
    return AppleText(words, length, links)
}

/** Gives a look to a stretch of the words, which keep it; the look itself is given back here. */
private fun CFMutableAttributedStringRef.look(start: Int, length: Int, name: CFStringRef?, look: CPointer<out CPointed>?) {
    if (look == null) return
    CFAttributedStringSetAttribute(this, CFRangeMake(start.toLong(), length.toLong()), name, look)
    CFRelease(look)
}

/** The font, the color and, for a footnote's number, the place above the line. */
private fun addLook(words: CFMutableAttributedStringRef, start: Int, length: Int, run: BookRun, text: PdfText, fonts: BookAppleFonts) {
    val size = if (run.noteNumber == null) text.size else text.size * RAISED_NUMBER_SIZE
    val font = fonts.fontFor(run.isBold, run.isItalic, size)
    CFAttributedStringSetAttribute(words, CFRangeMake(start.toLong(), length.toLong()), kCTFontAttributeName, font)
    val color = if (run.link == null) text.color else GhemotocLightColors.link
    words.look(start, length, kCTForegroundColorAttributeName, coreColor(color))
    if (run.noteNumber != null) {
        words.look(start, length, kCTBaselineOffsetAttributeName, coreNumber(text.size * RAISED_NUMBER_LIFT))
    }
}

private fun coreColor(color: Color) =
    CGColorCreateSRGB(color.red.toDouble(), color.green.toDouble(), color.blue.toDouble(), color.alpha.toDouble())

private fun coreNumber(number: Float) = memScoped {
    val value = alloc<kotlinx.cinterop.DoubleVar>()
    value.value = number.toDouble()
    CFNumberCreate(null, kCFNumberDoubleType, value.ptr)
}

/** The language, because Chinese and Japanese write some letters in their own form, and the direction. */
private fun addParagraphLook(words: CFMutableAttributedStringRef, length: Int, language: PdfLanguage) {
    words.look(0, length, kCTLanguageAttributeName, coreString(language.code))
    val style = memScoped {
        val direction = alloc<kotlinx.cinterop.ByteVar>()
        direction.value = (if (language.isRightToLeft) kCTWritingDirectionRightToLeft else kCTWritingDirectionLeftToRight).convert()
        val setting = alloc<CTParagraphStyleSetting>()
        setting.spec = kCTParagraphStyleSpecifierBaseWritingDirection
        setting.valueSize = sizeOf<kotlinx.cinterop.ByteVar>().convert()
        setting.value = direction.ptr
        CTParagraphStyleCreate(setting.ptr, 1u)
    }
    words.look(0, length, kCTParagraphStyleAttributeName, style)
}
