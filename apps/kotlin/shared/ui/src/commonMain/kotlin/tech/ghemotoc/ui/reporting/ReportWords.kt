/*
 * The words of the Report sheet, one per database value (APPS-HUB-2).
 * Who calls it: ReportSheet and its steps.
 * What it calls next: nothing; the texts are the website's own, from src/locales reporting.json.
 *
 * Each `when` lists every value, so a new reason or content type stops the build until it has words.
 */
package tech.ghemotoc.ui.reporting

import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reporting__dialog__detailsTooLong
import tech.ghemotoc.ui.resources.reporting__dialog__reasonMissing
import tech.ghemotoc.ui.resources.reporting__dialog__title__atlas_item
import tech.ghemotoc.ui.resources.reporting__dialog__title__chapter
import tech.ghemotoc.ui.resources.reporting__dialog__title__class_competition
import tech.ghemotoc.ui.resources.reporting__dialog__title__class_point_note
import tech.ghemotoc.ui.resources.reporting__dialog__title__class_teacher_note
import tech.ghemotoc.ui.resources.reporting__dialog__title__comment
import tech.ghemotoc.ui.resources.reporting__dialog__title__embed
import tech.ghemotoc.ui.resources.reporting__dialog__title__first_reader_answer
import tech.ghemotoc.ui.resources.reporting__dialog__title__forum_post
import tech.ghemotoc.ui.resources.reporting__dialog__title__forum_thread
import tech.ghemotoc.ui.resources.reporting__dialog__title__message
import tech.ghemotoc.ui.resources.reporting__dialog__title__picture
import tech.ghemotoc.ui.resources.reporting__dialog__title__profile
import tech.ghemotoc.ui.resources.reporting__dialog__title__reading_list
import tech.ghemotoc.ui.resources.reporting__dialog__title__shared_draft
import tech.ghemotoc.ui.resources.reporting__dialog__title__space
import tech.ghemotoc.ui.resources.reporting__dialog__title__space_join_note
import tech.ghemotoc.ui.resources.reporting__dialog__title__story
import tech.ghemotoc.ui.resources.reporting__dialog__title__story_series
import tech.ghemotoc.ui.resources.reporting__failures__paused
import tech.ghemotoc.ui.resources.reporting__failures__refused
import tech.ghemotoc.ui.resources.reporting__failures__signed_out
import tech.ghemotoc.ui.resources.reporting__failures__too_many
import tech.ghemotoc.ui.resources.reporting__failures__unreachable
import tech.ghemotoc.ui.resources.reporting__reasons__child_sexual_content__hint
import tech.ghemotoc.ui.resources.reporting__reasons__child_sexual_content__label
import tech.ghemotoc.ui.resources.reporting__reasons__copied_published_work__hint
import tech.ghemotoc.ui.resources.reporting__reasons__copied_published_work__label
import tech.ghemotoc.ui.resources.reporting__reasons__copyright__hint
import tech.ghemotoc.ui.resources.reporting__reasons__copyright__label
import tech.ghemotoc.ui.resources.reporting__reasons__harassment__hint
import tech.ghemotoc.ui.resources.reporting__reasons__harassment__label
import tech.ghemotoc.ui.resources.reporting__reasons__hate__hint
import tech.ghemotoc.ui.resources.reporting__reasons__hate__label
import tech.ghemotoc.ui.resources.reporting__reasons__illegal_content__hint
import tech.ghemotoc.ui.resources.reporting__reasons__illegal_content__label
import tech.ghemotoc.ui.resources.reporting__reasons__insults__hint
import tech.ghemotoc.ui.resources.reporting__reasons__insults__label
import tech.ghemotoc.ui.resources.reporting__reasons__other__hint
import tech.ghemotoc.ui.resources.reporting__reasons__other__label
import tech.ghemotoc.ui.resources.reporting__reasons__self_harm__hint
import tech.ghemotoc.ui.resources.reporting__reasons__self_harm__label
import tech.ghemotoc.ui.resources.reporting__reasons__spam__hint
import tech.ghemotoc.ui.resources.reporting__reasons__spam__label
import tech.ghemotoc.ui.resources.reporting__reasons__terrorism__hint
import tech.ghemotoc.ui.resources.reporting__reasons__terrorism__label
import tech.ghemotoc.ui.resources.reporting__reasons__threat_to_minor__hint
import tech.ghemotoc.ui.resources.reporting__reasons__threat_to_minor__label
import tech.ghemotoc.ui.resources.reporting__reasons__undisclosed_ai__hint
import tech.ghemotoc.ui.resources.reporting__reasons__undisclosed_ai__label

/** The sheet's title for a kind of content: "Report this story". */
internal fun titleFor(type: ReportableType): StringResource = when (type) {
    ReportableType.PROFILE -> Res.string.reporting__dialog__title__profile
    ReportableType.STORY -> Res.string.reporting__dialog__title__story
    ReportableType.CHAPTER -> Res.string.reporting__dialog__title__chapter
    ReportableType.COMMENT -> Res.string.reporting__dialog__title__comment
    ReportableType.PICTURE -> Res.string.reporting__dialog__title__picture
    ReportableType.EMBED -> Res.string.reporting__dialog__title__embed
    ReportableType.ATLAS_ITEM -> Res.string.reporting__dialog__title__atlas_item
    ReportableType.MESSAGE -> Res.string.reporting__dialog__title__message
    ReportableType.FORUM_THREAD -> Res.string.reporting__dialog__title__forum_thread
    ReportableType.FORUM_POST -> Res.string.reporting__dialog__title__forum_post
    ReportableType.SPACE -> Res.string.reporting__dialog__title__space
    ReportableType.SPACE_JOIN_NOTE -> Res.string.reporting__dialog__title__space_join_note
    ReportableType.READING_LIST -> Res.string.reporting__dialog__title__reading_list
    ReportableType.CLASS_POINT_NOTE -> Res.string.reporting__dialog__title__class_point_note
    ReportableType.CLASS_TEACHER_NOTE -> Res.string.reporting__dialog__title__class_teacher_note
    ReportableType.CLASS_COMPETITION -> Res.string.reporting__dialog__title__class_competition
    ReportableType.STORY_SERIES -> Res.string.reporting__dialog__title__story_series
    ReportableType.SHARED_DRAFT -> Res.string.reporting__dialog__title__shared_draft
    ReportableType.FIRST_READER_ANSWER -> Res.string.reporting__dialog__title__first_reader_answer
}

/** A reason's short name. */
internal fun labelFor(reason: ReportReason): StringResource = when (reason) {
    ReportReason.ILLEGAL_CONTENT -> Res.string.reporting__reasons__illegal_content__label
    ReportReason.HARASSMENT -> Res.string.reporting__reasons__harassment__label
    ReportReason.INSULTS -> Res.string.reporting__reasons__insults__label
    ReportReason.SELF_HARM -> Res.string.reporting__reasons__self_harm__label
    ReportReason.CHILD_SEXUAL_CONTENT -> Res.string.reporting__reasons__child_sexual_content__label
    ReportReason.THREAT_TO_MINOR -> Res.string.reporting__reasons__threat_to_minor__label
    ReportReason.TERRORISM -> Res.string.reporting__reasons__terrorism__label
    ReportReason.HATE -> Res.string.reporting__reasons__hate__label
    ReportReason.SPAM -> Res.string.reporting__reasons__spam__label
    ReportReason.COPYRIGHT -> Res.string.reporting__reasons__copyright__label
    ReportReason.COPIED_PUBLISHED_WORK -> Res.string.reporting__reasons__copied_published_work__label
    ReportReason.UNDISCLOSED_AI -> Res.string.reporting__reasons__undisclosed_ai__label
    ReportReason.OTHER -> Res.string.reporting__reasons__other__label
}

/** One line on what a reason covers. */
internal fun hintFor(reason: ReportReason): StringResource = when (reason) {
    ReportReason.ILLEGAL_CONTENT -> Res.string.reporting__reasons__illegal_content__hint
    ReportReason.HARASSMENT -> Res.string.reporting__reasons__harassment__hint
    ReportReason.INSULTS -> Res.string.reporting__reasons__insults__hint
    ReportReason.SELF_HARM -> Res.string.reporting__reasons__self_harm__hint
    ReportReason.CHILD_SEXUAL_CONTENT -> Res.string.reporting__reasons__child_sexual_content__hint
    ReportReason.THREAT_TO_MINOR -> Res.string.reporting__reasons__threat_to_minor__hint
    ReportReason.TERRORISM -> Res.string.reporting__reasons__terrorism__hint
    ReportReason.HATE -> Res.string.reporting__reasons__hate__hint
    ReportReason.SPAM -> Res.string.reporting__reasons__spam__hint
    ReportReason.COPYRIGHT -> Res.string.reporting__reasons__copyright__hint
    ReportReason.COPIED_PUBLISHED_WORK -> Res.string.reporting__reasons__copied_published_work__hint
    ReportReason.UNDISCLOSED_AI -> Res.string.reporting__reasons__undisclosed_ai__hint
    ReportReason.OTHER -> Res.string.reporting__reasons__other__hint
}

/** What to tell the member when a report didn't go through. */
internal fun messageFor(failure: ReportFailure): StringResource = when (failure) {
    ReportFailure.ReasonMissing -> Res.string.reporting__dialog__reasonMissing
    ReportFailure.DetailsTooLong -> Res.string.reporting__dialog__detailsTooLong
    ReportFailure.SignedOut -> Res.string.reporting__failures__signed_out
    ReportFailure.Refused -> Res.string.reporting__failures__refused
    ReportFailure.TooMany -> Res.string.reporting__failures__too_many
    ReportFailure.Paused -> Res.string.reporting__failures__paused
    ReportFailure.Unreachable -> Res.string.reporting__failures__unreachable
}
