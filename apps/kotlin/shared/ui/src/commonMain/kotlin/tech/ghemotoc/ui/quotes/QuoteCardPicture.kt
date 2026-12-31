/*
 * The quote card on screen and as a picture (S1-E16-39; board X14).
 *
 * What the reader sees is what they share: the card on screen is copied into a layer while it is
 * drawn, and the layer becomes the JPEG. Its colors are the day's, also at night.
 * Who calls it: QuoteCardWindow.
 * What it calls next: toJpeg() and bookFolder() of each platform.
 */
package tech.ghemotoc.ui.quotes

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.layer.GraphicsLayer
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.style.TextAlign
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okio.Path
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.platform.PhoneFile
import tech.ghemotoc.ui.platform.toJpeg
import tech.ghemotoc.ui.platform.writeFile
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__quote__words
import tech.ghemotoc.ui.resources.sharing__quote__altText
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocLightColors
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText

/** The finished picture in the app's temporary folder. */
data class QuoteCardFile(override val name: String, override val path: Path) : PhoneFile {
    override val mediaType: String get() = "image/jpeg"
}

/** The color of the card and of its circle under it. */
internal val QuoteColor.paper: Color
    get() = when (this) {
        QuoteColor.PINK -> GhemotocLightColors.cardPink
        QuoteColor.SKY -> GhemotocLightColors.cardSky
        QuoteColor.YELLOW -> GhemotocLightColors.cardYellow
        QuoteColor.LILAC -> GhemotocLightColors.cardLilac
    }

/**
 * The card: the passage, then the story, its writer and the product. A screen reader hears the
 * description the website gives such a picture.
 *
 * @param layer keeps a copy of the card, without the rounded corners.
 */
@Composable
internal fun QuoteCard(quoted: QuotedChapter, color: QuoteColor, layer: GraphicsLayer) {
    val description = stringResource(Res.string.sharing__quote__altText, quoted.storyTitle, quoted.writer, quoted.passage)
    val words = if (needsQuotationMarks(quoted.passage)) {
        stringResource(Res.string.appReader__quote__words, quoted.passage)
    } else {
        quoted.passage
    }
    Column(
        Modifier
            .fillMaxWidth()
            .clearAndSetSemantics {
                contentDescription = description
                role = Role.Image
            }
            .clip(RoundedCornerShape(GhemotocRadii.card))
            .drawWithContent {
                layer.record { this@drawWithContent.drawContent() }
                drawLayer(layer)
            }
            .background(color.paper)
            .padding(horizontal = GhemotocSpace.section, vertical = GhemotocSpace.huge),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.cardInside),
    ) {
        Text(
            words,
            // Lines of about the same length, so no last word stands alone.
            style = GhemotocText.passage.copy(lineBreak = LineBreak.Heading).inLanguage(quoted.languageCode),
            color = GhemotocLightColors.onCard,
            textAlign = TextAlign.Center,
        )
        FactsText(
            metaLine(quoted.storyTitle, quoted.writer, GhemotocBrand.productName),
            style = GhemotocText.meta,
            color = GhemotocLightColors.meta,
            textAlign = TextAlign.Center,
        )
    }
}

/**
 * Writes the card in [layer] to [folder] as [name].
 *
 * @return the file, or null when the phone could not make it.
 */
internal suspend fun quoteCardFile(layer: GraphicsLayer, folder: Path, name: String): QuoteCardFile? {
    val picture = layer.toImageBitmap()
    val bytes = withContext(Dispatchers.Default) { picture.toJpeg() } ?: return null
    return writeFile(folder, name, bytes)?.let { QuoteCardFile(name, it) }
}
