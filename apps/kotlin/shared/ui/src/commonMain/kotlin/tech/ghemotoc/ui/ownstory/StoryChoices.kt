/*
 * The choices of a story: what it is, who reads it, who comments, its status and its rating
 * (S1-E16-35; boards D16, D02b, D02c and D07 of 28 Dec 2026).
 * Who calls it: the steps of a new story, the windows of Story settings, and a poem's own rating.
 * What it calls next: ChoiceRows, with the website's own words.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.AiDisclosure
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.core.database.StoryVisibility
import tech.ghemotoc.data.CommentRule
import tech.ghemotoc.data.ratingsFor
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appOwnStory__hintPrivate
import tech.ghemotoc.ui.resources.appOwnStory__hintPublic
import tech.ghemotoc.ui.resources.appOwnStory__hintUnlisted
import tech.ghemotoc.ui.resources.appOwnStory__plays
import tech.ghemotoc.ui.resources.discovery__card__appOnly
import tech.ghemotoc.ui.resources.manageChapters__bookOfPoems
import tech.ghemotoc.ui.resources.reading__storyPage__webAndApp
import tech.ghemotoc.ui.resources.writing__aiDisclosure__ai_brainstorming
import tech.ghemotoc.ui.resources.writing__aiDisclosure__no_ai
import tech.ghemotoc.ui.resources.writing__aiDisclosure__partly_ai_written
import tech.ghemotoc.ui.resources.writing__comments__everyone
import tech.ghemotoc.ui.resources.writing__comments__everyoneNote
import tech.ghemotoc.ui.resources.writing__comments__followers
import tech.ghemotoc.ui.resources.writing__comments__followersNote
import tech.ghemotoc.ui.resources.writing__comments__nobody
import tech.ghemotoc.ui.resources.writing__comments__nobodyNote
import tech.ghemotoc.ui.resources.writing__rating__16_plus
import tech.ghemotoc.ui.resources.writing__rating__18_plus
import tech.ghemotoc.ui.resources.writing__rating__all_ages
import tech.ghemotoc.ui.resources.writing__status__completed
import tech.ghemotoc.ui.resources.writing__status__ongoing
import tech.ghemotoc.ui.resources.writing__visibility__options__private
import tech.ghemotoc.ui.resources.writing__visibility__options__public
import tech.ghemotoc.ui.resources.writing__visibility__options__unlisted
import tech.ghemotoc.ui.story.categoryName

/** The category whose chapters are poems, and the one written in scenes. */
internal const val POETRY = "poetry"
private const val PLAYS = "plays"

/** The four kinds of writing, in the website's order. */
private val categories = listOf("fiction", "nonfiction_essays", POETRY, PLAYS)

/** The answers a writer can give about AI; "not disclosed" is for staff only. */
private val aiAnswers = listOf(AiDisclosure.NO_AI, AiDisclosure.AI_BRAINSTORMING, AiDisclosure.PARTLY_AI_WRITTEN)

/** Fiction, Non-fiction, Poetry or Plays. */
@Composable
internal fun CategoryRows(picked: String?, onPick: (String) -> Unit) = ChoiceRows(
    categories,
    picked,
    nameOf = { categoryWord(it) },
    hintOf = {
        when (it) {
            POETRY -> stringResource(Res.string.manageChapters__bookOfPoems)
            PLAYS -> stringResource(Res.string.appOwnStory__plays)
            else -> null
        }
    },
    onPick = onPick,
)

/** Public, Unlisted or Private. */
@Composable
internal fun VisibilityRows(picked: StoryVisibility, onPick: (StoryVisibility) -> Unit) = ChoiceRows(
    listOf(StoryVisibility.PUBLIC, StoryVisibility.UNLISTED, StoryVisibility.PRIVATE),
    picked,
    nameOf = { stringResource(it.word) },
    hintOf = {
        stringResource(
            when (it) {
                StoryVisibility.PUBLIC -> Res.string.appOwnStory__hintPublic
                StoryVisibility.UNLISTED -> Res.string.appOwnStory__hintUnlisted
                StoryVisibility.PRIVATE -> Res.string.appOwnStory__hintPrivate
            },
        )
    },
    onPick = onPick,
)

/** On the web and in the app, or in the app only. */
@Composable
internal fun ReadOnRows(isAppOnly: Boolean, onPick: (Boolean) -> Unit) =
    ChoiceRows(listOf(false, true), isAppOnly, nameOf = { stringResource(readOnWord(it)) }, onPick = onPick)

/** The ratings this writer may give. */
@Composable
internal fun RatingRows(age: AgeBand, picked: StoryRating?, onPick: (StoryRating) -> Unit) =
    ChoiceRows(ratingsFor(age), picked?.asGiven, nameOf = { stringResource(it.word) }, onPick = onPick)

/** Whether AI had a part in it. */
@Composable
internal fun AiRows(picked: AiDisclosure?, onPick: (AiDisclosure) -> Unit) =
    ChoiceRows(aiAnswers, picked, nameOf = { aiWord(it) }, onPick = onPick)

/** Who can comment, and what becomes of the comments that are there. */
@Composable
internal fun CommentRows(picked: CommentRule, onPick: (CommentRule) -> Unit) = ChoiceRows(
    CommentRule.entries,
    picked,
    nameOf = { stringResource(it.word) },
    hintOf = {
        stringResource(
            when (it) {
                CommentRule.Everyone -> Res.string.writing__comments__everyoneNote
                CommentRule.Followers -> Res.string.writing__comments__followersNote
                CommentRule.Nobody -> Res.string.writing__comments__nobodyNote
            },
        )
    },
    onPick = onPick,
)

/** Ongoing or Completed. */
@Composable
internal fun StatusRows(isCompleted: Boolean, onPick: (Boolean) -> Unit) =
    ChoiceRows(listOf(false, true), isCompleted, nameOf = { stringResource(statusWord(it)) }, onPick = onPick)

/** A category's name, or the key of one this version doesn't know. */
@Composable
internal fun categoryWord(category: String): String = categoryName(category)?.let { stringResource(it) } ?: category

/** "Public", "Unlisted" or "Private". */
internal val StoryVisibility.word: StringResource
    get() = when (this) {
        StoryVisibility.PUBLIC -> Res.string.writing__visibility__options__public
        StoryVisibility.UNLISTED -> Res.string.writing__visibility__options__unlisted
        StoryVisibility.PRIVATE -> Res.string.writing__visibility__options__private
    }

/** "Everyone", "Followers only" or "Nobody". */
internal val CommentRule.word: StringResource
    get() = when (this) {
        CommentRule.Everyone -> Res.string.writing__comments__everyone
        CommentRule.Followers -> Res.string.writing__comments__followers
        CommentRule.Nobody -> Res.string.writing__comments__nobody
    }

/** The older 13+ is the same as Everyone since the ratings became three. */
internal val StoryRating.asGiven: StoryRating get() = if (this == StoryRating.V13_PLUS) StoryRating.ALL_AGES else this

/** "Everyone", "Young Adult" or "Adult". */
internal val StoryRating.word: StringResource
    get() = when (this) {
        StoryRating.ALL_AGES, StoryRating.V13_PLUS -> Res.string.writing__rating__all_ages
        StoryRating.V16_PLUS -> Res.string.writing__rating__16_plus
        StoryRating.V18_PLUS -> Res.string.writing__rating__18_plus
    }

/** "Web and app" or "In the app only". */
internal fun readOnWord(isAppOnly: Boolean): StringResource =
    if (isAppOnly) Res.string.discovery__card__appOnly else Res.string.reading__storyPage__webAndApp

/** "Ongoing" or "Completed". */
internal fun statusWord(isCompleted: Boolean): StringResource =
    if (isCompleted) Res.string.writing__status__completed else Res.string.writing__status__ongoing

/** "No AI" and the other answers. */
@Composable
internal fun aiWord(answer: AiDisclosure): String = stringResource(
    when (answer) {
        AiDisclosure.NO_AI -> Res.string.writing__aiDisclosure__no_ai
        AiDisclosure.AI_BRAINSTORMING -> Res.string.writing__aiDisclosure__ai_brainstorming
        else -> Res.string.writing__aiDisclosure__partly_ai_written
    },
)
