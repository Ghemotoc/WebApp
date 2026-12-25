/*
 * A certificate as a page for the printer, A4 on its side (S1-E16-25; the look of the website's
 * CertificateSheet.tsx, in a frame of the certificate's own color).
 * Who calls it: CertificateScreen, for Print or save as PDF.
 * What it calls next: nothing; the phone's own print window takes the page. CertificateWordsTest
 * covers it.
 *
 * It is a web page because both phones print one: Android through its WebView, Apple through its
 * print formatter. Sizes are in points of paper, so the apps' screen sizes don't apply here.
 */
package tech.ghemotoc.ui.certificates

/** The frame for each color a teacher can pick: the deep ends in the website's certificateLook.ts. */
private val frameColours = mapOf(
    "plum" to "#2A0E33",
    "ember" to "#6B1D12",
    "sea_glass" to "#0B3D3A",
    "pistachio" to "#1F3A0A",
    "candy" to "#5A0B2E",
    "crimson" to "#3B0A16",
    "cobalt" to "#172554",
    "autumn" to "#431407",
)

/** The page. @param lookColour the certificate's color, or null for the usual plum. */
fun certificateHtml(text: CertificateText, lookColour: String?): String {
    val frame = frameColours[lookColour] ?: frameColours.getValue("plum")
    val signatures = listOfNotNull(text.teacher, text.issuer).joinToString("") { (name, role) ->
        "<td><b class=\"signed\">${escapedHtml(name)}</b><br><span class=\"role\">${escapedHtml(role)}</span></td>"
    }
    return """<!DOCTYPE html>
<html lang="${text.language.code}"><head><meta charset="utf-8"><title>${escapedHtml(text.name)}</title><style>
@page { size: A4 landscape; margin: 12mm; }
body { margin: 0; font-family: Georgia, serif; color: #2A1E14; text-align: center; }
.sheet { border: 10pt solid $frame; padding: 40pt 48pt; box-sizing: border-box; min-height: 178mm;
  display: flex; flex-direction: column; justify-content: center; }
.kicker { font-size: 13pt; letter-spacing: 2pt; margin: 0 0 18pt; }
h1 { font-size: 38pt; margin: 0 0 14pt; color: #2A0E33; }
.sentence { font-size: 16pt; line-height: 1.5; margin: 0 0 34pt; }
table { margin: 0 auto 26pt; } td { padding: 0 28pt; font-size: 12pt; }
.signed { font-size: 15pt; } .foot { font-size: 11pt; color: #5A4A40; margin: 0 0 4pt; }
</style></head><body><div class="sheet">
<p class="kicker">${escapedHtml(text.kicker)}</p>
<h1>${escapedHtml(text.name)}</h1>
<p class="sentence">${sentenceHtml(text.sentence)}</p>
<table><tr>$signatures</tr></table>
<p class="foot">${escapedHtml(text.issued)}</p>
<p class="foot">${escapedHtml(text.check)}</p>
</div></body></html>"""
}

/** The sentence with the programme in bold, and everything a person typed made safe. */
private fun sentenceHtml(sentence: String): String = sentenceParts(sentence).joinToString("") { part ->
    if (part.isBold) "<b>${escapedHtml(part.words)}</b>" else escapedHtml(part.words)
}

/** [text] so that a name such as "A < B" prints as it is, and never as a mark of the page. */
fun escapedHtml(text: String): String =
    text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")
