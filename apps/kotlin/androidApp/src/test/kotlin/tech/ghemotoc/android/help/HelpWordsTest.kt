/* What Help and Legal work out before they draw anything (S1-E16-22). */
package tech.ghemotoc.android.help

import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.HelpContent
import tech.ghemotoc.data.HelpPage
import tech.ghemotoc.data.HelpQuestion
import tech.ghemotoc.ui.help.matching
import tech.ghemotoc.ui.legal.legalParts
import tech.ghemotoc.ui.pagetext.brandedMarkdown
import tech.ghemotoc.ui.pagetext.brandedWords
import tech.ghemotoc.ui.settings.describeDevice

private const val TERMS = """
Words before the first part are not shown.

## In short

- Be kind.

## What we believe

Everyone can write.

## 1. Who can join {{afterTheInvitedTest}}

**In short** (as on the board)

- From 13.

**Full text**

The whole rule.

### A smaller heading

More.

## Proposed additional sections

A note for the drafters.
"""

class HelpWordsTest {
    private val help = HelpContent(
        pages = listOf(HelpPage("delete", "Șterge contul", "Cont", "…"), HelpPage("covers", "Coperte", "Scris", "…")),
        questions = listOf(HelpQuestion("q", "Cine vede povestea?", "Toată lumea.")),
    )

    @Test
    fun aSearchWithoutAccentsFindsWordsWithThem() {
        assertEquals(listOf("delete"), help.matching("sterge CONT").pages.map { it.key })
        assertEquals(listOf("q"), help.matching("toata").questions.map { it.key })
        assertTrue(help.matching("salt").run { pages.isEmpty() && questions.isEmpty() })
    }

    @Test
    fun aWordOnlyInThePagesTextIsFoundAfterTheTitles() {
        val account = HelpContent(
            pages = listOf(
                HelpPage("log-in", "Log in", "Account", "Choose **Forgot your password?** It’s [here](/support/new)."),
                HelpPage("new-password", "Change the password", "Account", "Text."),
                HelpPage("comments", "Comments", "Reading", "Text."),
            ),
            questions = emptyList(),
        )
        assertEquals(listOf("new-password", "log-in"), account.matching("password").pages.map { it.key })
        assertEquals(listOf("log-in"), account.matching("it's here").pages.map { it.key })
        assertTrue(account.matching("support").pages.isEmpty(), "The address inside a link is not a word of the page")
    }

    @Test
    fun anEmptySearchLeavesEverything() = assertEquals(help, help.matching("  "))

    @Test
    fun aLegalTextIsCutAsOnTheWebsite() {
        val parts = legalParts(brandedMarkdown(TERMS))
        assertEquals(listOf("In short", "What we believe", "1. Who can join"), parts.map { it.title })
        assertNull(parts[1].short)
        assertEquals("Everyone can write.", parts[1].full)
        assertEquals("- From 13.", parts[2].short)
        assertContains(parts[2].full, "### A smaller heading")
    }

    @Test
    fun namesAndAddressesAreFilledIn() {
        val words = brandedMarkdown("{{productName}}: {{contactEmail}}, [privacy](/legal/privacy)")
        assertFalse("{{" in words)
        assertContains(words, "(mailto:${GhemotocBrand.contactEmail})")
        assertContains(words, "(${GhemotocBrand.siteUrl}/legal/privacy)")
        assertEquals("Write to ${GhemotocBrand.contactEmail}", brandedWords("Write to {{contactEmail}}"))
    }

    @Test
    fun aDeviceIsNamedByItsBrowserAndSystem() {
        val mac = describeDevice("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Chrome/140 Safari/537.36 Edg/140")
        assertEquals("Edge", mac.browser)
        assertEquals("Mac", mac.system)
        assertFalse(mac.isApp)
        assertTrue(describeDevice("ktor-client").isApp)
    }
}
