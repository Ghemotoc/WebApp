/*
 * Fills the brand's names and addresses into texts staff write (S1-E16-22; the website's
 * src/features/legal/lib/fillBrandTokens.ts and withBrand()).
 * Who calls it: the help pages and the legal pages.
 * What it calls next: GhemotocBrand, the one place that knows them.
 */
package tech.ghemotoc.ui.pagetext

import tech.ghemotoc.core.GhemotocBrand

/** A note for the people who draft the legal texts; no reader ever sees it. */
private const val DRAFTERS_NOTE = "{{afterTheInvitedTest}}"

/** A link inside a text to another page of the website, such as "](/legal/privacy". */
private const val INNER_LINK = "](/"

/** The values that read the same everywhere. */
private val plainTokens = mapOf(
    "{{productName}}" to GhemotocBrand.productName,
    "{{operatorName}}" to GhemotocBrand.operatorName,
    "{{operatorAddress}}" to GhemotocBrand.operatorAddress,
)

/** The addresses that become an email link in a text. */
private val emailTokens = mapOf(
    "{{contactEmail}}" to GhemotocBrand.contactEmail,
    "{{supportEmail}}" to GhemotocBrand.supportEmail,
    "{{privacyEmail}}" to GhemotocBrand.privacyEmail,
    "{{authoritiesEmail}}" to GhemotocBrand.authoritiesEmail,
)

private const val SITE_TOKEN = "{{siteUrl}}"

/** [text] in Markdown with its names filled in, its addresses as links and its inner links made whole. */
fun brandedMarkdown(text: String): String {
    val withNames = fill(text.replace(DRAFTERS_NOTE, ""), plainTokens) { it }
    val withEmails = fill(withNames, emailTokens) { "[$it](mailto:$it)" }
    return withEmails
        .replace(SITE_TOKEN, "[${GhemotocBrand.siteDomain}](${GhemotocBrand.siteUrl})")
        .replace(INNER_LINK, "](${GhemotocBrand.siteUrl}/")
}

/** [text] with its names and addresses as plain words, for a title or a row. */
fun brandedWords(text: String): String =
    fill(text, plainTokens + emailTokens) { it }.replace(SITE_TOKEN, GhemotocBrand.siteDomain)

/** Puts each token's value in its place, written the way [asText] says. */
private fun fill(text: String, tokens: Map<String, String>, asText: (String) -> String): String =
    tokens.entries.fold(text) { filled, (token, value) -> filled.replace(token, asText(value)) }
