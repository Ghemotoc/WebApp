/*
 * What stands above a chapter's first words: its title, who wrote it, a context note and the offer
 * to go back to a saved place (APPS-HUB-3; boards B02 and B25).
 * Who calls it: ReaderPage.
 * What it calls next: the website's terms page for "Why we publish it".
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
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
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Where the Terms explain why historical documents are published. */
private const val WHY_ADDRESS = "${GhemotocBrand.siteUrl}/legal/terms#section-16"

/** A chapter title's size beside the text (28 for 20). */
private const val TITLE_SIZE = 1.4f

/** The title and the credit line. */
@Composable
internal fun ChapterHead(chapter: ChapterAnswer, look: TextLook) {
    Column(Modifier.fillMaxWidth().padding(top = 16.dp, bottom = 8.dp), Arrangement.spacedBy(8.dp)) {
        val title = look.scaled(TITLE_SIZE, FontWeight.SemiBold)
        Text(
            titleOf(chapter),
            Modifier.semantics { heading() },
            // A title of two lines sits closer than running text does.
            style = title.copy(lineHeight = title.fontSize * TITLE_LINE, color = GhemotocTokens.colors.heading),
        )
        Text(creditLine(chapter), style = MaterialTheme.typography.bodySmall, color = GhemotocTokens.colors.meta)
    }
}

private const val TITLE_LINE = 1.25f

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
        Column(Modifier.fillMaxWidth().padding(16.dp)) {
            if (isFirstChapter) {
                Text(
                    stringResource(Res.string.historicalDocument__historicalGate__noteTitle),
                    Modifier.semantics { heading() }.padding(bottom = 4.dp),
                    style = MaterialTheme.typography.titleSmall,
                    color = GhemotocTokens.colors.heading,
                )
            }
            Text(stringResource(body), style = MaterialTheme.typography.bodyMedium, color = GhemotocTokens.colors.body)
            LinkButton(stringResource(Res.string.historicalDocument__historicalGate__whyWePublish)) { browser.openUri(WHY_ADDRESS) }
        }
    }
}

/** "You stopped 40% through this chapter." and the way there. */
@Composable
internal fun SavedPlaceOffer(percent: Double, isPoem: Boolean, onGo: () -> Unit) {
    val words = if (isPoem) Res.string.reading__reader__savedPlace_poem else Res.string.reading__reader__savedPlace
    QuietBox {
        Row(Modifier.fillMaxWidth().padding(start = 16.dp, end = 4.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(
                stringResource(words, percent.roundToInt()),
                Modifier.weight(1f).padding(vertical = 12.dp),
                style = MaterialTheme.typography.bodyMedium,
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
    TextButton(onClick, Modifier.heightIn(min = 48.dp)) {
        Text(words, style = MaterialTheme.typography.labelLarge, color = GhemotocTokens.colors.link)
    }
}
