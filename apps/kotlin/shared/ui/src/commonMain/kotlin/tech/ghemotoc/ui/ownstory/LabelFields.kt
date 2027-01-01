/*
 * The rating, the labels and the AI answer of a story (S1-E16-35; board D02c, and the rows Rating,
 * Labels and AI of board D07).
 * Who calls it: step 5 of a new story shows every part; a window of Story settings shows one, and
 * the others when they need an answer too.
 * What it calls next: StoryChoices.kt. StoryLabels says what is still missing.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.core.database.StoryRatingReason
import tech.ghemotoc.data.LONGEST_CONTENT_NOTE
import tech.ghemotoc.data.MissingLabel
import tech.ghemotoc.data.StoryLabels
import tech.ghemotoc.data.needsReasons
import tech.ghemotoc.ui.components.CheckRow
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.writing__errors__abuseNeedsNote
import tech.ghemotoc.ui.resources.writing__errors__abuseNeedsRating
import tech.ghemotoc.ui.resources.writing__errors__aiRequired
import tech.ghemotoc.ui.resources.writing__errors__ratingReasonsMissing
import tech.ghemotoc.ui.resources.writing__errors__ratingRequired
import tech.ghemotoc.ui.resources.writing__labels__abuse
import tech.ghemotoc.ui.resources.writing__labels__abuseHint
import tech.ghemotoc.ui.resources.writing__labels__ai
import tech.ghemotoc.ui.resources.writing__labels__contentNote
import tech.ghemotoc.ui.resources.writing__labels__contentNoteHint
import tech.ghemotoc.ui.resources.writing__labels__fanFiction
import tech.ghemotoc.ui.resources.writing__labels__heading
import tech.ghemotoc.ui.resources.writing__labels__parody
import tech.ghemotoc.ui.resources.writing__labels__rating
import tech.ghemotoc.ui.resources.writing__labels__ratingUnderEighteen
import tech.ghemotoc.ui.resources.writing__labels__ratingUnderSixteen
import tech.ghemotoc.ui.resources.writing__labels__reasonNames__dark_themes
import tech.ghemotoc.ui.resources.writing__labels__reasonNames__drugs
import tech.ghemotoc.ui.resources.writing__labels__reasonNames__graphic_violence
import tech.ghemotoc.ui.resources.writing__labels__reasonNames__nudity
import tech.ghemotoc.ui.resources.writing__labels__reasonNames__self_harm
import tech.ghemotoc.ui.resources.writing__labels__reasonNames__sexual_content
import tech.ghemotoc.ui.resources.writing__labels__reasonNames__strong_language
import tech.ghemotoc.ui.resources.writing__labels__reasons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The three parts, in the order of the page. */
internal enum class LabelPart { Rating, Labels, Ai }

/** The part where a missing answer is given. */
internal val MissingLabel.part: LabelPart
    get() = when (this) {
        MissingLabel.Rating, MissingLabel.Reasons, MissingLabel.HigherRating -> LabelPart.Rating
        MissingLabel.ContentNote -> LabelPart.Labels
        MissingLabel.Ai -> LabelPart.Ai
    }

/**
 * The parts under each other.
 *
 * @param age decides which ratings there are to pick.
 * @param missing what to answer before it can be saved; empty until the writer pressed the button.
 */
@Composable
internal fun LabelFields(
    labels: StoryLabels,
    age: AgeBand,
    missing: Set<MissingLabel>,
    parts: Set<LabelPart> = LabelPart.entries.toSet(),
    onChange: (StoryLabels) -> Unit,
) {
    // A window with one part already carries its name as the title.
    val hasHeadings = parts.size > 1
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
        if (LabelPart.Rating in parts) RatingPart(labels, age, missing, hasHeadings, onChange)
        if (LabelPart.Labels in parts) LabelsPart(labels, missing, hasHeadings, onChange)
        if (LabelPart.Ai in parts) {
            Column {
                SettingsGroup(stringResource(Res.string.writing__labels__ai)) {
                    row { AiRows(labels.ai) { onChange(labels.copy(ai = it)) } }
                }
                Problem(missing, MissingLabel.Ai, Res.string.writing__errors__aiRequired)
            }
        }
    }
}

/** The rating, and under Young Adult and Adult the reasons for it. */
@Composable
private fun RatingPart(
    labels: StoryLabels,
    age: AgeBand,
    missing: Set<MissingLabel>,
    hasHeading: Boolean,
    onChange: (StoryLabels) -> Unit,
) {
    val rating = labels.rating
    Column {
        SettingsGroup(stringResource(Res.string.writing__labels__rating).takeIf { hasHeading }, hint = fewerRatings(age)) {
            row { RatingRows(age, rating) { onChange(labels.rated(it)) } }
        }
        Problem(missing, MissingLabel.Rating, Res.string.writing__errors__ratingRequired)
        Problem(missing, MissingLabel.HigherRating, Res.string.writing__errors__abuseNeedsRating)
    }
    if (rating?.needsReasons != true) return
    Column {
        SettingsGroup(stringResource(Res.string.writing__labels__reasons, stringResource(rating.word))) {
            StoryRatingReason.entries.forEach { reason ->
                row { CheckRow(stringResource(reason.word), null, reason in labels.reasons) { onChange(labels.toggled(reason)) } }
            }
        }
        Problem(missing, MissingLabel.Reasons, Res.string.writing__errors__ratingReasonsMissing)
    }
}

/** Why a younger writer sees fewer ratings, or null for an adult. */
@Composable
private fun fewerRatings(age: AgeBand): String? = when (age) {
    AgeBand.V18_PLUS, AgeBand.UNKNOWN -> null
    AgeBand.V16_TO_17 -> stringResource(Res.string.writing__labels__ratingUnderEighteen)
    AgeBand.V13_TO_15, AgeBand.UNDER_13 -> stringResource(Res.string.writing__labels__ratingUnderSixteen)
}

/** Fan fiction, parody, and a story about abuse with the note readers see first. */
@Composable
private fun LabelsPart(
    labels: StoryLabels,
    missing: Set<MissingLabel>,
    hasHeading: Boolean,
    onChange: (StoryLabels) -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        SettingsGroup(stringResource(Res.string.writing__labels__heading).takeIf { hasHeading }) {
            row {
                CheckRow(stringResource(Res.string.writing__labels__fanFiction), null, labels.isFanFiction) {
                    onChange(labels.copy(isFanFiction = it))
                }
            }
            row {
                CheckRow(stringResource(Res.string.writing__labels__parody), null, labels.isParody) {
                    onChange(labels.copy(isParody = it))
                }
            }
            row {
                CheckRow(
                    stringResource(Res.string.writing__labels__abuse),
                    stringResource(Res.string.writing__labels__abuseHint).takeIf { labels.hasAbuse },
                    labels.hasAbuse,
                ) { onChange(labels.copy(hasAbuse = it)) }
            }
        }
        // A note that is already there stays in sight, so nobody forgets that readers see it.
        if (labels.hasAbuse || labels.contentNote.isNotEmpty()) ContentNote(labels, missing, onChange)
    }
}

/** The note readers see before the story; it stops taking letters at the database's limit. */
@Composable
private fun ContentNote(labels: StoryLabels, missing: Set<MissingLabel>, onChange: (StoryLabels) -> Unit) {
    val note = labels.contentNote
    TextField(
        stringResource(Res.string.writing__labels__contentNote),
        note,
        onValueChange = { onChange(labels.copy(contentNote = it.take(LONGEST_CONTENT_NOTE))) },
        problem = stringResource(Res.string.writing__errors__abuseNeedsNote).takeIf { MissingLabel.ContentNote in missing },
        hint = stringResource(Res.string.writing__labels__contentNoteHint, note.length, LONGEST_CONTENT_NOTE),
        minLines = 2,
    )
}

/** What to answer, right under its rows. */
@Composable
private fun Problem(missing: Set<MissingLabel>, label: MissingLabel, words: StringResource) {
    if (label in missing) ProblemLine(stringResource(words))
}

/** A reason in the website's words. */
private val StoryRatingReason.word: StringResource
    get() = when (this) {
        StoryRatingReason.SEXUAL_CONTENT -> Res.string.writing__labels__reasonNames__sexual_content
        StoryRatingReason.NUDITY -> Res.string.writing__labels__reasonNames__nudity
        StoryRatingReason.GRAPHIC_VIOLENCE -> Res.string.writing__labels__reasonNames__graphic_violence
        StoryRatingReason.STRONG_LANGUAGE -> Res.string.writing__labels__reasonNames__strong_language
        StoryRatingReason.DRUGS -> Res.string.writing__labels__reasonNames__drugs
        StoryRatingReason.SELF_HARM -> Res.string.writing__labels__reasonNames__self_harm
        StoryRatingReason.DARK_THEMES -> Res.string.writing__labels__reasonNames__dark_themes
    }
