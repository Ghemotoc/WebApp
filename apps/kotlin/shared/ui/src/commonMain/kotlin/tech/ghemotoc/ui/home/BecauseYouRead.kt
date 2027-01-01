/*
 * "Because you read …" on Home: stories that other readers of a finished story finished too
 * (S1-E16-39; the website's BecauseYouReadShelf, S1-E15-06).
 * Who calls it: HomeRepository reads it; HomeList draws the shelf.
 * What it calls next: because_you_read(), which works the row out when asked and keeps nothing. It
 * answers with none for a member who switched "Suggestions from reading" off.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import kotlinx.serialization.Serializable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__suggestions__becauseYouRead
import tech.ghemotoc.ui.resources.discovery__suggestions__whyBecause
import tech.ghemotoc.ui.stories.ShelfCovers
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The answer. @property source the finished story the row starts from, or null for no row. */
@Serializable
data class BecauseYouReadAnswer(val source: StoryCardAnswer? = null, val stories: List<StoryCardAnswer> = emptyList())

/** A row with something in it. */
data class BecauseYouRead(val source: StoryCardAnswer, val stories: List<StoryCardAnswer>)

/** The row, or null without a finished story or anything to suggest. */
fun BecauseYouReadAnswer.asRow(): BecauseYouRead? = source?.takeIf { stories.isNotEmpty() }?.let { BecauseYouRead(it, stories) }

/** The shelf, with one line on why it is here and where to switch it off (DSA art. 27). */
@Composable
internal fun BecauseYouReadShelf(row: BecauseYouRead, onOpen: (StoryCardAnswer) -> Unit) {
    val title = row.source.title
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PageSection(top = GhemotocSpace.section) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                SectionTitle(stringResource(Res.string.discovery__suggestions__becauseYouRead, title))
                Text(
                    stringResource(Res.string.discovery__suggestions__whyBecause, title),
                    style = GhemotocText.meta,
                    color = GhemotocTokens.colors.meta,
                )
            }
        }
        ShelfCovers(row.stories, onOpen)
    }
}
