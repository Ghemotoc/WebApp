/*
 * A passage from a classic at the top of Home for somebody without an account (S1-E16-18a; board
 * X06).
 * Who calls it: HomeList, with the passage HomeRepository read.
 * What it calls next: ContentCard and PassageText; the button opens the chapter.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.classCompetitions__winner__readChapter
import tech.ghemotoc.ui.stories.PassageText
import tech.ghemotoc.ui.stories.classicAuthorName
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What landing_passage() answers: a paragraph of a classic for all ages.
 *
 * @property passage the words, with the poet's own lines when it is from a poem.
 */
@Serializable
data class PassageAnswer(
    val passage: String,
    @SerialName("story_slug") val storySlug: String,
    @SerialName("story_title") val storyTitle: String,
    val author: String,
    @SerialName("chapter_code") val chapterCode: String,
    @SerialName("chapter_title") val chapterTitle: String = "",
)

/**
 * The card: the passage, where it is from and the way to its chapter.
 *
 * @param onRead opens a chapter: the story's slug, then the chapter's code.
 */
@Composable
internal fun PassageCard(passage: PassageAnswer, onRead: (storySlug: String, chapterCode: String) -> Unit) {
    val colors = GhemotocTokens.colors
    ContentCard(color = colors.cardSky) {
        PassageText(passage.passage, colors.onCard)
        FactsText(
            metaLine(passage.storyTitle, classicAuthorName(passage.author), passage.chapterTitle),
            style = GhemotocText.meta,
            color = colors.onCard,
        )
        QuietButton(
            stringResource(Res.string.classCompetitions__winner__readChapter),
            onClick = { onRead(passage.storySlug, passage.chapterCode) },
            modifier = Modifier.padding(top = GhemotocSpace.tiny),
            isSmall = true,
        )
    }
}
