/*
 * The Continue reading card on Home: the story and the place in it, with one main button (board
 * A01) and the bar of what is read (S1-E16-55). It has no cover (Robert, 23 Dec 2026).
 * Who calls it: HomeList, for a member with an unfinished story.
 * What it calls next: ActionCard, which draws it, and ContinueFacts for the minutes left (S1-E16-48).
 */
package tech.ghemotoc.ui.home

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ActionCard
import tech.ghemotoc.ui.components.CardAction
import tech.ghemotoc.ui.components.ReadingBar
import tech.ghemotoc.ui.continuing.placeFacts
import tech.ghemotoc.ui.continuing.rememberMinutes
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__continue__button
import tech.ghemotoc.ui.resources.library__continue__buttonLabel
import tech.ghemotoc.ui.stories.metaLine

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
    // "Chapter 14 · 2 min left", as in the bar and the menu's box; a named part goes by its name.
    val facts = placeFacts(story, target, rememberMinutes(reading))
    ActionCard(story.title, metaLine(*facts.toTypedArray()), action, story.languageCode) { ReadingBar(target.percentRead) }
}
