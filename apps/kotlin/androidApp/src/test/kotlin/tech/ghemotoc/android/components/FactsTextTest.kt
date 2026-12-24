/*
 * The dots between facts, where the facts wrap (S1-E16-18c).
 */
package tech.ghemotoc.android.components

import androidx.compose.ui.text.AnnotatedString
import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.components.withoutDotsAtBreaks

class FactsTextTest {
    private val facts = AnnotatedString("Lia · 6 chapters · All ages")

    private fun wrappedAt(word: String) = withoutDotsAtBreaks(facts, listOf(facts.text.indexOf(word))).text

    @Test
    fun `facts on one line keep their dots`() = assertEquals(facts, withoutDotsAtBreaks(facts, emptyList()))

    @Test
    fun `a dot that would end a line goes`() = assertEquals("Lia · 6 chapters\nAll ages", wrappedAt("All"))

    @Test
    fun `a dot that would start a line goes`() = assertEquals("Lia · 6 chapters\nAll ages", wrappedAt("· All"))

    @Test
    fun `a break inside a fact changes nothing`() = assertEquals(facts.text, wrappedAt("chapters"))
}
