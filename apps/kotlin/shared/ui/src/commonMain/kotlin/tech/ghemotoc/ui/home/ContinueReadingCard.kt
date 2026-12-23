/*
 * Home's pink Continue reading card (APPS-HUB-1; board A01).
 * Who calls it: HomeScreen, for a member with an unfinished story.
 * What it calls next: the reader, through onContinue.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coverFor
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__poemPlace
import tech.ghemotoc.ui.resources.hub__hub__continue__continueLabel
import tech.ghemotoc.ui.resources.hub__hub__continue__heading
import tech.ghemotoc.ui.resources.hub__hub__continue__placeNamed
import tech.ghemotoc.ui.resources.hub__hub__continue__placeNumberOnly
import tech.ghemotoc.ui.resources.hub__hub__home__newChapter__progress
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.chapterNameInSentence
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** From this text size the words need the card's whole width, so they move under the cover. */
private const val STACKED_FONT_SCALE = 1.5f

/** Narrower than this, the words beside the cover would be a few letters a line; they go under it. */
private val SideBySideWidth = GhemotocFixed.continueSideBySideFrom

/**
 * The card.
 *
 * @param reading the story and the place in it.
 * @param onContinue opens a chapter: the story's slug, then the chapter's code.
 */
@Composable
fun ContinueReadingCard(
    reading: ContinueReadingAnswer,
    onContinue: (storySlug: String, chapterCode: String) -> Unit,
    modifier: Modifier = Modifier,
) {
    val story = reading.story
    val target = continueTarget(reading.place)
    val openChapter: () -> Unit = { onContinue(story.slug, target.chapterCode) }
    // The tap listener outlives a refresh, so it always opens the newest chapter.
    val currentOpenChapter by rememberUpdatedState(openChapter)
    val card = modifier
        .fillMaxWidth()
        .background(GhemotocTokens.colors.cardPink, RoundedCornerShape(GhemotocRadii.card))
        // A tap anywhere on the card continues too. Screen readers meet the button alone, so
        // they don't hear the same action twice.
        .pointerInput(Unit) { detectTapGestures { currentOpenChapter() } }
        .padding(GhemotocSpace.cardInside)
    val hasLargeText = LocalDensity.current.fontScale >= STACKED_FONT_SCALE
    BoxWithConstraints(card) {
        if (hasLargeText || maxWidth < SideBySideWidth) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
                CardCover(story)
                CardWords(story, target, onContinue = openChapter)
            }
        } else {
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
                CardCover(story)
                CardWords(story, target, onContinue = openChapter, Modifier.weight(1f))
            }
        }
    }
}

/** The cover; the title and writer stand beside it as text, so it says nothing itself. */
@Composable
private fun CardCover(story: StoryCardAnswer) {
    StoryCover(story.title, story.writer.shownName, coverFor(story.coverSource), GhemotocSize.coverShelf)
}

/** The title, the place and the button. */
@Composable
private fun CardWords(
    story: StoryCardAnswer,
    target: ContinueTarget,
    onContinue: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = GhemotocTokens.colors
    Column(modifier, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        Text(
            story.title,
            modifier = Modifier.semantics { heading() },
            style = GhemotocText.titleCard.inLanguage(story.languageCode),
            color = colors.onCard,
        )
        Text(placeLine(story, target), style = GhemotocText.meta, color = colors.onCard)
        MainButton(
            text = stringResource(Res.string.hub__hub__continue__heading),
            onClick = onContinue,
            modifier = Modifier.padding(top = GhemotocSpace.tiny),
            spokenText = stringResource(Res.string.hub__hub__continue__continueLabel, story.title),
            isSmall = true,
        )
    }
}

/** "inkwolf · chapter 14 · 60% read"; a prologue or another named part goes by its name. */
@Composable
private fun placeLine(story: StoryCardAnswer, target: ContinueTarget): String {
    val writer = story.writer.shownName
    val number = target.kindNumber
    val place = when {
        target.kind != NUMBERED_CHAPTER || number == null -> {
            val name = stringResource(chapterNameInSentence(target.kind))
            stringResource(Res.string.hub__hub__continue__placeNamed, writer, name)
        }
        story.isPoetry -> stringResource(Res.string.appHome__poemPlace, writer, number)
        else -> stringResource(Res.string.hub__hub__continue__placeNumberOnly, writer, number)
    }
    val progress = target.percentRead?.let { stringResource(Res.string.hub__hub__home__newChapter__progress, it) }
    return metaLine(place, progress)
}
