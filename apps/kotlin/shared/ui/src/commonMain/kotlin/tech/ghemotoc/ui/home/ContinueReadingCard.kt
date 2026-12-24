/*
 * The Continue reading card on Home: the story and the place in it, with one main button (board
 * A01). It has no cover (Robert, 23 Dec 2026).
 * Who calls it: HomeList, for a member with an unfinished story.
 * What it calls next: ActionCard, which draws it.
 */
package tech.ghemotoc.ui.home

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ActionCard
import tech.ghemotoc.ui.components.CardAction
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.hub__hub__home__newChapter__progress
import tech.ghemotoc.ui.resources.library__continue__button
import tech.ghemotoc.ui.resources.library__continue__buttonLabel
import tech.ghemotoc.ui.stories.chapterWords
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The card.
 *
 * @param reading the story and the place in it.
 * @param onContinue opens a chapter: the story's slug, then the chapter's code.
 */
@Composable
fun ContinueReadingCard(reading: ContinueReadingAnswer, onContinue: (storySlug: String, chapterCode: String) -> Unit) {
    val story = reading.story
    val target = continueTarget(reading.place)
    val action = CardAction(
        stringResource(Res.string.library__continue__button),
        stringResource(Res.string.library__continue__buttonLabel, story.title),
    ) { onContinue(story.slug, target.chapterCode) }
    // "Chapter 14 · 60% read"; a prologue or another named part goes by its name.
    val progress = target.percentRead?.let { stringResource(Res.string.hub__hub__home__newChapter__progress, it) }
    val facts = metaLine(chapterWords(story, target.kind, target.kindNumber), progress)
    ActionCard(story.title, facts, action, GhemotocTokens.colors.cardPink, story.languageCode)
}
