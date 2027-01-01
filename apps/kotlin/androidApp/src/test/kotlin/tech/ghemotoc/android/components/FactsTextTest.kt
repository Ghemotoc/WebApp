/*
 * A line of facts that doesn't fit: each fact on its own line, without the dots (S1-E16-49). Whether
 * it fits is seen on every screen by ScreenPicturesTest, through pictures/LinesOfFacts.kt.
 */
package tech.ghemotoc.android.components

import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.components.factsOnOwnLines

class FactsTextTest {
    @Test
    fun `each fact gets its own line, without a dot`() =
        assertEquals("Lia\n6 chapters\nAll ages", factsOnOwnLines(AnnotatedString("Lia · 6 chapters · All ages")).text)

    @Test
    fun `one fact stays as it is`() = assertEquals("The Salt Mine Choir", factsOnOwnLines(AnnotatedString("The Salt Mine Choir")).text)

    @Test
    fun `a bold word stays bold on its own line`() {
        val new = buildAnnotatedString {
            withStyle(SpanStyle(fontWeight = FontWeight.SemiBold)) { append("New") }
            append(" · inkwolf · 14 replies")
        }
        val bold = factsOnOwnLines(new).spanStyles.single()
        assertEquals(0 to 3, bold.start to bold.end)
    }
}
