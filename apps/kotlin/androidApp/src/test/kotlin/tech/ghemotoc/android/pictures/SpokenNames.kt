/*
 * Looks at every picture for what a screen reader or a finger can't use: a control without a name, and
 * one that is smaller than WCAG 2.2 allows (S1-E16-39), so a new screen that forgets a name fails the test.
 * Who calls it: OpenApp.savePicture() collects, and ScreenPicturesTest checks at its end.
 * What it calls next: nothing.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull

/** The smallest control that WCAG 2.2 AA allows, in dp (2.5.8). */
private const val SMALLEST_TARGET = 24

/** The mark Compose puts on a link inside a text. */
private const val LINK_IN_TEXT = "LinkTestMarker"

/** The controls found so far, each with the picture it is in. */
internal object SpokenNames {
    private val nameless = mutableSetOf<String>()
    private val small = mutableSetOf<String>()

    /** Every control without a name in a picture taken so far. */
    val missing: Set<String> get() = nameless

    /** Every control that is too small to hit. */
    val tooSmall: Set<String> get() = small

    /**
     * Adds what [node] and everything in it offers in the picture called [name].
     *
     * @param node as a screen reader sees it.
     * @param density how many pixels a dp is.
     */
    fun lookAt(node: SemanticsNode, name: String, density: Float) {
        if (node.isControl() && !node.boundsInRoot.isEmpty) {
            val spoken = node.spokenName()
            if (spoken.isBlank()) nameless += "$name: at ${node.boundsInRoot}, in \"${node.parent?.spokenName()}\""
            // A finger may land beside the drawing, so its room counts and not its size.
            val room = node.touchBoundsInRoot
            if (minOf(room.width, room.height) < SMALLEST_TARGET * density) small += "$name: $spoken"
        }
        node.children.forEach { lookAt(it, name, density) }
    }

    /**
     * Something to press or to type in. A link inside a text is none: a screen reader offers it with
     * the text it stands in, and WCAG leaves its size to the line.
     */
    private fun SemanticsNode.isControl(): Boolean =
        (SemanticsActions.OnClick in config || SemanticsActions.SetText in config) && config.none { it.key.name == LINK_IN_TEXT }

    /** What a screen reader says for this control: its own name or words, also those of the parts it joins. */
    private fun SemanticsNode.spokenName(): String {
        val names = config.getOrNull(SemanticsProperties.ContentDescription).orEmpty()
        val words = config.getOrNull(SemanticsProperties.Text).orEmpty().map { it.text }
        return (names + words).joinToString(" ")
    }
}
