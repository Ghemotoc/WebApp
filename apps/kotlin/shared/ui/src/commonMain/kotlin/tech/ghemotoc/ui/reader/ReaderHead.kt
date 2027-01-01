/*
 * What stands above a chapter's first words: its title, who wrote it, a context note and the offer
 * to go back to a saved place (APPS-HUB-3; boards B02 and B25).
 * Who calls it: ReaderPage.
 * What it calls next: the website's terms page for "Why we publish it".
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__noteBody
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__noteTitle
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__side
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__whyWePublish
import tech.ghemotoc.ui.resources.reading__reader__goToSavedPlace
import tech.ghemotoc.ui.resources.reading__reader__savedPlace
import tech.ghemotoc.ui.resources.reading__reader__savedPlace_poem
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Where the Terms explain why historical documents are published. */
private const val WHY_ADDRESS = "${GhemotocBrand.siteUrl}/legal/terms#section-16"

/** Whose classic it is, or whose translation, in the middle over the text. */
@Composable
internal fun ChapterCredit(chapter: ChapterAnswer) =
    FactsText(
        creditLine(chapter),
        Modifier.fillMaxWidth(),
        style = GhemotocText.meta,
        color = GhemotocTokens.colors.meta,
        textAlign = TextAlign.Center,
    )

/** The note above a historical document: in full on the first chapter, one line on the others. */
@Composable
internal fun HistoricalNote(isFirstChapter: Boolean) {
    val browser = LocalUriHandler.current
    val body = if (isFirstChapter) {
        Res.string.historicalDocument__historicalGate__noteBody
    } else {
        Res.string.historicalDocument__historicalGate__side
    }
    ContentCard(gap = GhemotocSpace.tiny) {
        if (isFirstChapter) {
            Text(
                stringResource(Res.string.historicalDocument__historicalGate__noteTitle),
                Modifier.semantics { heading() },
                style = GhemotocText.label,
                color = GhemotocTokens.colors.heading,
            )
        }
        Text(stringResource(body), style = GhemotocText.body, color = GhemotocTokens.colors.body)
        LinkButton(stringResource(Res.string.historicalDocument__historicalGate__whyWePublish), onClick = { browser.openUri(WHY_ADDRESS) })
    }
}

/** "You stopped 40% through this chapter." and the way there. */
@Composable
internal fun SavedPlaceOffer(percent: Double, isPoem: Boolean, onGo: () -> Unit) {
    val words = if (isPoem) Res.string.reading__reader__savedPlace_poem else Res.string.reading__reader__savedPlace
    ContentCard(gap = GhemotocSpace.tiny, endsInLink = true) {
        Text(stringResource(words, percent.roundToInt()), style = GhemotocText.body, color = GhemotocTokens.colors.body)
        LinkButton(stringResource(Res.string.reading__reader__goToSavedPlace), onGo)
    }
}
