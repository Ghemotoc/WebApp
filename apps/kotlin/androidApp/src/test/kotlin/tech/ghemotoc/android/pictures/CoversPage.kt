/*
 * Covers with the titles that are hardest to fit, at two widths the app draws (S1-E3-21): long
 * words, long titles, several authors and other scripts, so a word that breaks is seen in one look.
 * It is never in the app.
 * Who calls it: ScreenCamera, for ScreenPicturesTest.
 * What it calls next: StoryCover.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import tech.ghemotoc.core.rules.CoverTitleFont
import tech.ghemotoc.core.rules.CoverTitleLook
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.covers.CoverColour
import tech.ghemotoc.ui.covers.CoverPattern
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The pages of [Shot] that show shared parts and not the app; FloatingTabs is one tab without Android's frame. */
enum class TestPage { Parts, Covers, FloatingTabs }

/** Too narrow for the writer's name, and wide enough for it. */
private val WIDTHS = listOf(96.dp, 120.dp)

/** Titles that broke or ran off a cover before, with their writers. */
private val HARD_TITLES = listOf(
    "Yttrandefrihet" to "Viktor Rydberg",
    "Tre pepparkaksgubbar" to "Astrid Gullstrand",
    "Om arternas uppkomst genom naturligt urval eller de bäst utrustade rasernas bestånd i kampen" to "Charles Darwin",
    "Donaudampfschifffahrtsgesellschaft" to "Jacob Grimm, Wilhelm Grimm, Ludwig Achim von Arnim, Clemens Brentano",
    "Вишневецький" to "Пантелеймон Куліш",
    "吾輩は猫である、名前はまだ無い" to "夏目漱石",
)

/** The page: a line of covers for each title, in the three looks. */
@Composable
internal fun CoversPage() = Column(
    Modifier.fillMaxSize().background(GhemotocTokens.colors.paper).padding(GhemotocSpace.pageMargin),
    verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
) {
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        HARD_TITLES.forEach { (title, writer) ->
            WIDTHS.forEach { width -> StoryCover(title, writer, LABEL, width) }
            StoryCover(title, writer, BIG_TITLE, WIDTHS[1])
            StoryCover(title, writer, BIG_TITLE.copy(look = CoverTitleLook.INITIAL, font = CoverTitleFont.HAND), WIDTHS[1])
        }
    }
}

private val LABEL = CoverChoice(CoverPattern.WAVES, CoverColour.SKY, CoverColour.VIOLET)
private val BIG_TITLE = CoverChoice(null, CoverColour.YELLOW, CoverColour.INK, look = CoverTitleLook.BIG_TITLE)
