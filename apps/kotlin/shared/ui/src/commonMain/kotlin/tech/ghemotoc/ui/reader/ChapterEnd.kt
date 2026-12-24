/*
 * What comes after a chapter's last words: the like, the next chapter or the end of the story, or a
 * line for visitors who see only the first part (APPS-HUB-3; boards B03, B27 and B27b).
 * Who calls it: ReaderPage.
 * What it calls next: ReaderActions.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__theEnd
import tech.ghemotoc.ui.resources.discovery__card__chapters
import tech.ghemotoc.ui.resources.reading__likes__count
import tech.ghemotoc.ui.resources.reading__likes__like
import tech.ghemotoc.ui.resources.reading__likes__likeWord
import tech.ghemotoc.ui.resources.reading__likes__liked
import tech.ghemotoc.ui.resources.reading__reader__backToStory
import tech.ghemotoc.ui.resources.reading__reader__latestChapter
import tech.ghemotoc.ui.resources.reading__reader__previousChapter
import tech.ghemotoc.ui.resources.reading__storyPage__poemCountFact
import tech.ghemotoc.ui.resources.sharedLink__teaser__promptBody
import tech.ghemotoc.ui.resources.sharedLink__teaser__promptTitle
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
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium, bottom = GhemotocSpace.section),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
    ) {
        if (chapter.isFirstPartOnly) {
            TeaserEnd()
            return@Column
        }
        val like = content.like
        // Writers don't like their own chapters; the database refuses it too.
        if (like != null && chapter.isOwner != true) LikeButton(like, actions.like)
        WhatComesNext(chapter, actions)
        chapter.previousCode?.let { code ->
            LinkButton(stringResource(Res.string.reading__reader__previousChapter), onClick = { actions.openChapter(code) })
        }
    }
}

/** The next chapter, "The end", or word that no more is out yet. */
@Composable
private fun WhatComesNext(chapter: ChapterAnswer, actions: ReaderActions) {
    val next = chapter.nextCode
    when {
        next != null -> ButtonGroup { MainButton(nextWords(chapter), onClick = { actions.openChapter(next) }) }
        chapter.isStoryEnd -> {
            SectionTitle(stringResource(Res.string.appReader__theEnd))
            val count = if (chapter.isAPoem) Res.plurals.reading__storyPage__poemCountFact else Res.plurals.discovery__card__chapters
            QuietLine(metaLine(chapter.story.title, pluralStringResource(count, chapter.total, chapter.total)))
            ButtonGroup { MainButton(stringResource(Res.string.reading__reader__backToStory), actions.openStory) }
        }
        else -> {
            QuietLine(stringResource(Res.string.reading__reader__latestChapter))
            ButtonGroup { MainButton(stringResource(Res.string.reading__reader__backToStory), actions.openStory) }
        }
    }
}

/** Visitors read the first part; an account opens the rest, so the two ways in stand right here. */
@Composable
private fun TeaserEnd() {
    SectionTitle(stringResource(Res.string.sharedLink__teaser__promptTitle))
    Text(
        stringResource(Res.string.sharedLink__teaser__promptBody, GhemotocBrand.productName),
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
    )
    JoinOrLogIn()
}

/** One small line. */
@Composable
private fun QuietLine(words: String) {
    Text(words, style = GhemotocText.body, color = GhemotocTokens.colors.meta)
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
