/*
 * What comes after a chapter's last words: the next chapter or the end of the story and the like,
 * or the ways in for visitors who see only the first part (APPS-HUB-3; in this look since
 * S1-E16-18f; boards B03, B05 and X07).
 * Who calls it: ReaderPage.
 * What it calls next: ReaderActions, NextBookButton, CommentsChip, and ChapterPoints in a class.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.story.ThankWriter
import tech.ghemotoc.ui.classes.ChapterPoints
import tech.ghemotoc.ui.comments.CommentsChip
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__joinToRead
import tech.ghemotoc.ui.resources.appReader__theEnd
import tech.ghemotoc.ui.resources.reading__likes__count
import tech.ghemotoc.ui.resources.reading__likes__like
import tech.ghemotoc.ui.resources.reading__likes__likeWord
import tech.ghemotoc.ui.resources.reading__likes__liked
import tech.ghemotoc.ui.resources.reading__reader__backToStory
import tech.ghemotoc.ui.resources.reading__reader__latestChapter
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The end of the text on screen, whichever kind of end it is. */
@Composable
internal fun ChapterEnd(content: ReaderContent.Chapter, actions: ReaderActions) {
    val chapter = content.answer
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.small, bottom = GhemotocSpace.section),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section),
    ) {
        if (chapter.isFirstPartOnly) {
            TeaserEnd()
            return@Column
        }
        WhatComesNext(chapter, content.nextBook, actions)
        content.thanks?.let { ThankWriter(it.isSent, actions.thank) }
        val like = content.like
        ChipRow(from = Alignment.CenterHorizontally) {
            // Writers don't like their own chapters; the database refuses it too.
            if (like != null && chapter.isOwner != true) LikeButton(like, actions.like)
            CommentsChip(actions.comments, actions.openComments)
        }
        // Class points, for a chapter shared with a class the reader is in.
        if (content.isMember) ChapterPoints(chapter.id, titleOf(chapter))
    }
}

/** The next chapter, "The end", or word that no more is out yet, with one button. A finished book offers the next one. */
@Composable
private fun WhatComesNext(chapter: ChapterAnswer, nextBook: NextBook?, actions: ReaderActions) {
    val next = chapter.nextCode
    when {
        next != null -> {
            endOfChapterWords(chapter)?.let { QuietLine(it) }
            ButtonGroup { MainButton(nextWords(chapter), onClick = { actions.openChapter(next) }) }
        }
        chapter.isStoryEnd -> {
            Text(
                stringResource(Res.string.appReader__theEnd),
                Modifier.semantics { heading() },
                style = GhemotocText.titleMessage,
                color = GhemotocTokens.colors.heading,
            )
            if (nextBook != null) NextBookButton(nextBook, actions.openBook) else BackToStory(actions)
        }
        else -> {
            QuietLine(stringResource(Res.string.reading__reader__latestChapter))
            BackToStory(actions)
        }
    }
}

/** The way back when there is nothing more to read. */
@Composable
private fun BackToStory(actions: ReaderActions) =
    ButtonGroup { MainButton(stringResource(Res.string.reading__reader__backToStory), actions.openStory) }

/** Visitors read the first part; an account opens the rest, so the two ways in stand right here. */
@Composable
private fun TeaserEnd() {
    ContentCard(gap = GhemotocSpace.large) {
        Text(
            stringResource(Res.string.appReader__joinToRead),
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titleCard,
            color = GhemotocTokens.colors.onCard,
            textAlign = TextAlign.Center,
        )
        JoinOrLogIn()
    }
}

/** One small line in the middle. */
@Composable
private fun QuietLine(words: String) {
    Text(words, style = GhemotocText.meta, color = GhemotocTokens.colors.meta, textAlign = TextAlign.Center)
}

/** "Like · 214"; pressed, it turns to the selected colours, says Liked and shows a tick. */
@Composable
private fun LikeButton(like: ChapterLike, onLike: (Boolean) -> Unit) {
    val count = pluralStringResource(Res.plurals.reading__likes__count, like.likeCount, like.likeCount)
    val spokenName = "${stringResource(Res.string.reading__likes__like)}, $count"
    val word = stringResource(if (like.liked) Res.string.reading__likes__liked else Res.string.reading__likes__likeWord)
    val words = if (like.likeCount > 0) metaLine(word, like.likeCount.toString()) else word
    Chip(words, isOn = like.liked, icon = GhemotocIcons.Heart, spokenName = spokenName) { onLike(!like.liked) }
}
