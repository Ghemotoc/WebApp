/*
 * What stands above a chapter's first words: its title, who wrote it, a context note and the offer
 * to go back to a saved place (APPS-HUB-3; boards B02 and B25).
 * Who calls it: ReaderPage.
 * What it calls next: the website's terms page for "Why we publish it".
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__noteBody
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__noteTitle
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__side
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__whyWePublish
import tech.ghemotoc.ui.resources.reading__reader__goToSavedPlace
import tech.ghemotoc.ui.resources.reading__reader__savedPlace
import tech.ghemotoc.ui.resources.reading__reader__savedPlace_poem
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Where the Terms explain why historical documents are published. */
private const val WHY_ADDRESS = "${GhemotocBrand.siteUrl}/legal/terms#section-16"

/** Whose story it is and who translated it. The chapter's title is in the bar, so it isn't repeated here (board B02). */
@Composable
internal fun ChapterCredit(chapter: ChapterAnswer) =
    Text(
        creditLine(chapter),
        Modifier.padding(top = GhemotocSpace.large),
        style = GhemotocText.meta,
        color = GhemotocTokens.colors.meta,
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
    QuietBox {
        Column(Modifier.fillMaxWidth().padding(GhemotocSpace.cardInside)) {
            if (isFirstChapter) {
                Text(
                    stringResource(Res.string.historicalDocument__historicalGate__noteTitle),
                    Modifier.semantics { heading() }.padding(bottom = GhemotocSpace.tiny),
                    style = GhemotocText.label,
                    color = GhemotocTokens.colors.heading,
                )
            }
            Text(stringResource(body), style = GhemotocText.body, color = GhemotocTokens.colors.body)
            LinkButton(stringResource(Res.string.historicalDocument__historicalGate__whyWePublish)) { browser.openUri(WHY_ADDRESS) }
        }
    }
}

/** "You stopped 40% through this chapter." and the way there. */
@Composable
internal fun SavedPlaceOffer(percent: Double, isPoem: Boolean, onGo: () -> Unit) {
    val words = if (isPoem) Res.string.reading__reader__savedPlace_poem else Res.string.reading__reader__savedPlace
    QuietBox {
        Row(
            Modifier.fillMaxWidth().padding(start = GhemotocSpace.large, end = GhemotocSpace.tiny),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                stringResource(words, percent.roundToInt()),
                Modifier.weight(1f).padding(vertical = GhemotocSpace.medium),
                style = GhemotocText.body,
                color = GhemotocTokens.colors.body,
            )
            LinkButton(stringResource(Res.string.reading__reader__goToSavedPlace), onGo)
        }
    }
}

/** A flat box on the page. */
@Composable
private fun QuietBox(content: @Composable () -> Unit) {
    val shape = RoundedCornerShape(GhemotocRadii.card)
    Column(Modifier.fillMaxWidth().clip(shape).background(GhemotocTokens.colors.surfaceBox)) { content() }
}

/** A text button in the link colour, 48 dp tall. */
@Composable
internal fun LinkButton(words: String, onClick: () -> Unit) {
    TextButton(onClick, Modifier.heightIn(min = GhemotocSize.touch)) {
        Text(words, style = GhemotocText.button, color = GhemotocTokens.colors.link)
    }
}
