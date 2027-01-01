/*
 * The app's words for the values a notification holds: decisions, things, ranks and settings
 * (S1-E16-23; the groups of the website's notifications.json).
 * Who calls it: noteText().
 * What it calls next: nothing.
 *
 * A value this version of the app doesn't know gets the plainest word of its group.
 */
package tech.ghemotoc.ui.inbox

import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.notifications__appealOutcomes__open
import tech.ghemotoc.ui.resources.notifications__appealOutcomes__overturned
import tech.ghemotoc.ui.resources.notifications__appealOutcomes__upheld
import tech.ghemotoc.ui.resources.notifications__decisions__ban
import tech.ghemotoc.ui.resources.notifications__decisions__hide
import tech.ghemotoc.ui.resources.notifications__decisions__no_action
import tech.ghemotoc.ui.resources.notifications__decisions__public_note
import tech.ghemotoc.ui.resources.notifications__decisions__remove
import tech.ghemotoc.ui.resources.notifications__decisions__restrict
import tech.ghemotoc.ui.resources.notifications__decisions__suspend
import tech.ghemotoc.ui.resources.notifications__decisions__warn
import tech.ghemotoc.ui.resources.notifications__items__atlas_item
import tech.ghemotoc.ui.resources.notifications__items__chapter
import tech.ghemotoc.ui.resources.notifications__items__class_competition
import tech.ghemotoc.ui.resources.notifications__items__class_point_note
import tech.ghemotoc.ui.resources.notifications__items__class_teacher_note
import tech.ghemotoc.ui.resources.notifications__items__comment
import tech.ghemotoc.ui.resources.notifications__items__embed
import tech.ghemotoc.ui.resources.notifications__items__first_reader_answer
import tech.ghemotoc.ui.resources.notifications__items__forum_post
import tech.ghemotoc.ui.resources.notifications__items__forum_thread
import tech.ghemotoc.ui.resources.notifications__items__message
import tech.ghemotoc.ui.resources.notifications__items__other
import tech.ghemotoc.ui.resources.notifications__items__picture
import tech.ghemotoc.ui.resources.notifications__items__profile
import tech.ghemotoc.ui.resources.notifications__items__reading_list
import tech.ghemotoc.ui.resources.notifications__items__shared_draft
import tech.ghemotoc.ui.resources.notifications__items__space
import tech.ghemotoc.ui.resources.notifications__items__space_join_note
import tech.ghemotoc.ui.resources.notifications__items__story
import tech.ghemotoc.ui.resources.notifications__items__story_series
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__account
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__avatar
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__bio
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__birth_date
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__country
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__handle
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__locale
import tech.ghemotoc.ui.resources.notifications__profileChangeDetails__pen_name
import tech.ghemotoc.ui.resources.notifications__rankNames__new_writer
import tech.ghemotoc.ui.resources.notifications__rankNames__novelist
import tech.ghemotoc.ui.resources.notifications__rankNames__storyteller
import tech.ghemotoc.ui.resources.notifications__rankNames__writer
import tech.ghemotoc.ui.resources.notifications__reportOutcomes__acted
import tech.ghemotoc.ui.resources.notifications__reportOutcomes__no_action
import tech.ghemotoc.ui.resources.notifications__reportOutcomes__removed
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__category_slug
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__comments_enabled
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__completion_status
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__cover
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__deals_with_abuse_or_coercion
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__is_fan_fiction
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__is_parody
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__language_code
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__rating
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__settings
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__tag_names
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__title
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__visibility
import tech.ghemotoc.ui.resources.notifications__statementDecisions__ai_label_added
import tech.ghemotoc.ui.resources.notifications__statementDecisions__ban
import tech.ghemotoc.ui.resources.notifications__statementDecisions__contest_disqualified
import tech.ghemotoc.ui.resources.notifications__statementDecisions__cover_hidden
import tech.ghemotoc.ui.resources.notifications__statementDecisions__hide
import tech.ghemotoc.ui.resources.notifications__statementDecisions__public_note
import tech.ghemotoc.ui.resources.notifications__statementDecisions__rating_raised
import tech.ghemotoc.ui.resources.notifications__statementDecisions__remove
import tech.ghemotoc.ui.resources.notifications__statementDecisions__reporting_pause
import tech.ghemotoc.ui.resources.notifications__statementDecisions__restrict
import tech.ghemotoc.ui.resources.notifications__statementDecisions__suspend
import tech.ghemotoc.ui.resources.notifications__statementDecisions__title_hidden
import tech.ghemotoc.ui.resources.notifications__statementDecisions__warn

/** "a moderator hid something you posted.": what the reasons sent with a decision are for. */
internal fun statementWords(action: String): StringResource = when (action) {
    "remove" -> Res.string.notifications__statementDecisions__remove
    "restrict" -> Res.string.notifications__statementDecisions__restrict
    "warn" -> Res.string.notifications__statementDecisions__warn
    "suspend" -> Res.string.notifications__statementDecisions__suspend
    "ban" -> Res.string.notifications__statementDecisions__ban
    "public_note" -> Res.string.notifications__statementDecisions__public_note
    "reporting_pause" -> Res.string.notifications__statementDecisions__reporting_pause
    "rating_raised" -> Res.string.notifications__statementDecisions__rating_raised
    "ai_label_added" -> Res.string.notifications__statementDecisions__ai_label_added
    "title_hidden" -> Res.string.notifications__statementDecisions__title_hidden
    "cover_hidden" -> Res.string.notifications__statementDecisions__cover_hidden
    "contest_disqualified" -> Res.string.notifications__statementDecisions__contest_disqualified
    else -> Res.string.notifications__statementDecisions__hide
}

/** "a moderator hid %1 from other people.", with [itemWords] in the gap. */
internal fun decisionWords(decision: String?): StringResource = when (decision) {
    "hide" -> Res.string.notifications__decisions__hide
    "remove" -> Res.string.notifications__decisions__remove
    "restrict" -> Res.string.notifications__decisions__restrict
    "warn" -> Res.string.notifications__decisions__warn
    "suspend" -> Res.string.notifications__decisions__suspend
    "ban" -> Res.string.notifications__decisions__ban
    "public_note" -> Res.string.notifications__decisions__public_note
    else -> Res.string.notifications__decisions__no_action
}

/** "your story", "your comment" and so on. */
internal fun itemWords(itemType: String?): StringResource = when (itemType) {
    "story" -> Res.string.notifications__items__story
    "chapter" -> Res.string.notifications__items__chapter
    "comment" -> Res.string.notifications__items__comment
    "profile" -> Res.string.notifications__items__profile
    "picture" -> Res.string.notifications__items__picture
    "embed" -> Res.string.notifications__items__embed
    "atlas_item" -> Res.string.notifications__items__atlas_item
    "message" -> Res.string.notifications__items__message
    "forum_thread" -> Res.string.notifications__items__forum_thread
    "forum_post" -> Res.string.notifications__items__forum_post
    "space" -> Res.string.notifications__items__space
    "space_join_note" -> Res.string.notifications__items__space_join_note
    "reading_list" -> Res.string.notifications__items__reading_list
    "class_point_note" -> Res.string.notifications__items__class_point_note
    "class_teacher_note" -> Res.string.notifications__items__class_teacher_note
    "class_competition" -> Res.string.notifications__items__class_competition
    "story_series" -> Res.string.notifications__items__story_series
    "shared_draft" -> Res.string.notifications__items__shared_draft
    "first_reader_answer" -> Res.string.notifications__items__first_reader_answer
    else -> Res.string.notifications__items__other
}

/** How a report ended, with its reference in the gap. */
internal fun reportOutcomeWords(outcome: String?): StringResource = when (outcome) {
    "removed" -> Res.string.notifications__reportOutcomes__removed
    "no_action" -> Res.string.notifications__reportOutcomes__no_action
    else -> Res.string.notifications__reportOutcomes__acted
}

/** How an appeal ended, with its reference in the gap. */
internal fun appealOutcomeWords(outcome: String?): StringResource = when (outcome) {
    "open" -> Res.string.notifications__appealOutcomes__open
    "overturned" -> Res.string.notifications__appealOutcomes__overturned
    else -> Res.string.notifications__appealOutcomes__upheld
}

/** "the rating", "the tags" and so on: what changed about a story. */
internal fun storyFieldWords(field: String): StringResource = when (field) {
    "rating" -> Res.string.notifications__staffChangeFields__rating
    "completion_status" -> Res.string.notifications__staffChangeFields__completion_status
    "comments_enabled" -> Res.string.notifications__staffChangeFields__comments_enabled
    "category_slug" -> Res.string.notifications__staffChangeFields__category_slug
    "language_code" -> Res.string.notifications__staffChangeFields__language_code
    "is_fan_fiction" -> Res.string.notifications__staffChangeFields__is_fan_fiction
    "is_parody" -> Res.string.notifications__staffChangeFields__is_parody
    "deals_with_abuse_or_coercion" -> Res.string.notifications__staffChangeFields__deals_with_abuse_or_coercion
    "tag_names" -> Res.string.notifications__staffChangeFields__tag_names
    "visibility" -> Res.string.notifications__staffChangeFields__visibility
    "title" -> Res.string.notifications__staffChangeFields__title
    "cover" -> Res.string.notifications__staffChangeFields__cover
    else -> Res.string.notifications__staffChangeFields__settings
}

/** "username", "bio" and so on: what changed about an account. */
internal fun accountDetailWords(detail: String?): StringResource = when (detail) {
    "handle" -> Res.string.notifications__profileChangeDetails__handle
    "pen_name" -> Res.string.notifications__profileChangeDetails__pen_name
    "bio" -> Res.string.notifications__profileChangeDetails__bio
    "avatar" -> Res.string.notifications__profileChangeDetails__avatar
    "country" -> Res.string.notifications__profileChangeDetails__country
    "locale" -> Res.string.notifications__profileChangeDetails__locale
    "birth_date" -> Res.string.notifications__profileChangeDetails__birth_date
    else -> Res.string.notifications__profileChangeDetails__account
}

/** A writer's rank. */
internal fun rankWords(rank: String?): StringResource = when (rank) {
    "novelist" -> Res.string.notifications__rankNames__novelist
    "storyteller" -> Res.string.notifications__rankNames__storyteller
    "writer" -> Res.string.notifications__rankNames__writer
    else -> Res.string.notifications__rankNames__new_writer
}
