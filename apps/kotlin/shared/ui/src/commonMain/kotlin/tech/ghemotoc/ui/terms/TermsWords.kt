/*
 * What changed in the terms, in words (S1-E16-37). The words are the website's own.
 * Who calls it: TermsCard, TermsMessage and TermsBeforePosting.
 * What it calls next: the generated texts; the changes themselves come from the database.
 */
package tech.ghemotoc.ui.terms

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.LegalUpdate
import tech.ghemotoc.ui.legal.documentName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.legal__update__change
import tech.ghemotoc.ui.resources.legal__update__titleMany
import tech.ghemotoc.ui.resources.legal__update__titleOne

/** "We’ve updated the Terms", or "We’ve updated our rules" for more than one document. */
@Composable
internal fun termsTitle(updates: List<LegalUpdate>): String {
    val only = updates.singleOrNull() ?: return stringResource(Res.string.legal__update__titleMany)
    return stringResource(Res.string.legal__update__titleOne, nameOf(only))
}

/** What changed, a sentence for each document that says so. */
@Composable
internal fun termsChanges(updates: List<LegalUpdate>): List<String> = updates.mapNotNull { update ->
    // The English order of the placeholders: version, document, summary.
    update.summary?.let { stringResource(Res.string.legal__update__change, update.version, nameOf(update), it) }
}

/** The document's name, or its address for one the app doesn't know yet. */
@Composable
private fun nameOf(update: LegalUpdate): String = documentName(update.slug) ?: update.slug
