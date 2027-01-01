/*
 * Looks at every picture for a line of facts that wrapped and kept its dots (S1-E16-49), so a new
 * screen that draws metaLine() without FactsText fails the test.
 * Who calls it: OpenApp.savePicture() collects, and ScreenPicturesTest checks at its end.
 * What it calls next: nothing.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.TextLayoutResult

/** What stands between two facts. */
private const val DOT = " · "

/** The lines found so far, each with the picture it is in. */
internal object LinesOfFacts {
    private val withDots = mutableSetOf<String>()

    /** Every wrapped line with a dot in a picture taken so far. */
    val found: Set<String> get() = withDots

    /** Adds what [node] and everything in it draws in the picture called [name]. */
    fun lookAt(node: SemanticsNode, name: String) {
        layoutOf(node)?.wrappedParagraphs()?.filter { DOT in it }?.forEach { withDots += "$name: $it" }
        node.children.forEach { lookAt(it, name) }
    }

    /** How the words of [node] are drawn, or null for a node without words. */
    private fun layoutOf(node: SemanticsNode): TextLayoutResult? {
        val layouts = mutableListOf<TextLayoutResult>()
        node.config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(layouts)
        return layouts.firstOrNull()
    }

    /** The paragraphs that take more than one line. */
    private fun TextLayoutResult.wrappedParagraphs(): List<String> {
        val starts = (1 until lineCount).map { getLineStart(it) }
        var start = 0
        return layoutInput.text.text.split('\n').filter { paragraph ->
            val end = start + paragraph.length
            val hasWrapped = starts.any { it > start && it <= end }
            start = end + 1
            hasWrapped
        }
    }
}
