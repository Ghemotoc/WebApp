/*
 * What one notification says and which page it opens (S1-E16-23; the website's
 * src/features/notifications/lib/notificationText.ts: change the website first).
 * Who calls it: InboxRepository, which leaves out a note without words, and NotificationRow.
 * What it calls next: the name lists in NoteNames.kt. NoteTextTest covers the rules.
 *
 * What people did takes one short title ("inkwolf published The lamp room") with the story under
 * it. Everything else keeps the website's sentence, with who says it under it.
 */
package tech.ghemotoc.ui.inbox

import kotlin.time.Instant
import org.jetbrains.compose.resources.PluralStringResource
import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__rows__chapterNumber
import tech.ghemotoc.ui.resources.appInbox__rows__commented
import tech.ghemotoc.ui.resources.appInbox__rows__following
import tech.ghemotoc.ui.resources.appInbox__rows__published
import tech.ghemotoc.ui.resources.appInbox__rows__reacted
import tech.ghemotoc.ui.resources.appInbox__rows__replied
import tech.ghemotoc.ui.resources.notifications__automaticDecisions__hide
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__list
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__settings
import tech.ghemotoc.ui.resources.notifications__staffChangeFields__yourStory
import tech.ghemotoc.ui.resources.notifications__what__accountUnused
import tech.ghemotoc.ui.resources.notifications__what__accountUnusedClosed
import tech.ghemotoc.ui.resources.notifications__what__ageCheck18Invite
import tech.ghemotoc.ui.resources.notifications__what__ageCheckDecided
import tech.ghemotoc.ui.resources.notifications__what__assignmentDue
import tech.ghemotoc.ui.resources.notifications__what__bannerChangeRequested
import tech.ghemotoc.ui.resources.notifications__what__certificateIssued
import tech.ghemotoc.ui.resources.notifications__what__certificateIssuedPlain
import tech.ghemotoc.ui.resources.notifications__what__classArchived
import tech.ghemotoc.ui.resources.notifications__what__classCompetitionResults
import tech.ghemotoc.ui.resources.notifications__what__classCompetitionWon
import tech.ghemotoc.ui.resources.notifications__what__classReadersChoice
import tech.ghemotoc.ui.resources.notifications__what__commentsResumed
import tech.ghemotoc.ui.resources.notifications__what__contestCertificateIssued
import tech.ghemotoc.ui.resources.notifications__what__dataExportReady
import tech.ghemotoc.ui.resources.notifications__what__dataRequestConfirm
import tech.ghemotoc.ui.resources.notifications__what__dataRequestCopyReady
import tech.ghemotoc.ui.resources.notifications__what__dataRequestExtended
import tech.ghemotoc.ui.resources.notifications__what__forumReply
import tech.ghemotoc.ui.resources.notifications__what__homeCommentInvited
import tech.ghemotoc.ui.resources.notifications__what__landingEntriesOpen
import tech.ghemotoc.ui.resources.notifications__what__landingEntriesOpenGone
import tech.ghemotoc.ui.resources.notifications__what__liveSessionSoon
import tech.ghemotoc.ui.resources.notifications__what__liveSessionSoonGone
import tech.ghemotoc.ui.resources.notifications__what__loginMethodAdded
import tech.ghemotoc.ui.resources.notifications__what__loginMethodRemoved
import tech.ghemotoc.ui.resources.notifications__what__mailReply
import tech.ghemotoc.ui.resources.notifications__what__parentConsentAgreed
import tech.ghemotoc.ui.resources.notifications__what__parentConsentWithdrawn
import tech.ghemotoc.ui.resources.notifications__what__rankReached
import tech.ghemotoc.ui.resources.notifications__what__readingReminder
import tech.ghemotoc.ui.resources.notifications__what__seriesNewBook
import tech.ghemotoc.ui.resources.notifications__what__signatureChangeRequested
import tech.ghemotoc.ui.resources.notifications__what__spaceHandoverOffered
import tech.ghemotoc.ui.resources.notifications__what__spaceJoinApproved
import tech.ghemotoc.ui.resources.notifications__what__spaceJoinRequest
import tech.ghemotoc.ui.resources.notifications__what__spaceModeratorInvited
import tech.ghemotoc.ui.resources.notifications__what__spotlightAgreed
import tech.ghemotoc.ui.resources.notifications__what__spotlightWithdrawn
import tech.ghemotoc.ui.resources.notifications__what__staffChangedProfile
import tech.ghemotoc.ui.resources.notifications__what__staffChangedStory
import tech.ghemotoc.ui.resources.notifications__what__staffPutBackPassage
import tech.ghemotoc.ui.resources.notifications__what__staffShowedChapter
import tech.ghemotoc.ui.resources.notifications__what__staffShowedCover
import tech.ghemotoc.ui.resources.notifications__what__staffShowedStory
import tech.ghemotoc.ui.resources.notifications__what__staffShowedTitle
import tech.ghemotoc.ui.resources.notifications__what__storiesExportReady
import tech.ghemotoc.ui.resources.notifications__what__storyCompleted
import tech.ghemotoc.ui.resources.notifications__what__storyFeatured
import tech.ghemotoc.ui.resources.notifications__what__storyFinished
import tech.ghemotoc.ui.resources.notifications__what__tagRejected
import tech.ghemotoc.ui.resources.notifications__what__teacherBadgeRemoved
import tech.ghemotoc.ui.resources.notifications__what__teacherCheckDecided
import tech.ghemotoc.ui.resources.notifications__what__teamMessage
import tech.ghemotoc.ui.resources.notifications__what__waitlistAdmitted
import tech.ghemotoc.ui.resources.notifications__who__many
import tech.ghemotoc.ui.resources.notifications__who__moderationTeam
import tech.ghemotoc.ui.resources.notifications__who__parentOrGuardian
import tech.ghemotoc.ui.resources.notifications__who__rank
import tech.ghemotoc.ui.resources.notifications__who__reminder
import tech.ghemotoc.ui.resources.notifications__who__someone
import tech.ghemotoc.ui.resources.notifications__who__story
import tech.ghemotoc.ui.resources.notifications__who__two
import tech.ghemotoc.ui.resources.notifications__who__yourLibrary
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.chapterNameInSentence

/**
 * One row's words.
 *
 * @property title what happened.
 * @property line the story it happened in, who says it, or the reason that was given; may be null.
 * @property address the website's address of the page it is about, or null when that is gone.
 */
data class NoteText(val title: Words, val line: Words? = null, val address: String? = null)

/**
 * The words for [note].
 *
 * @param language "ro" or "en", for a page that is written in both.
 * @return null for a kind this version of the app doesn't know, which then doesn't show.
 */
fun noteText(note: NoteAnswer, language: String): NoteText? =
    chapterNote(note)
        ?: peopleNote(note)
        ?: storyNote(note)
        ?: moderationNote(note)
        ?: accountNote(note)
        ?: spaceNote(note)
        ?: reminderNote(note, language)

// ---- Chapters and comments ----

/** A new chapter, or comments, answers and reactions on one. */
private fun chapterNote(note: NoteAnswer): NoteText? {
    val chapter = chapterInTitle(note)
    val title = when (note.kind) {
        "new_chapter" -> byPeople(note, Res.plurals.appInbox__rows__published, publishedName(note) ?: chapter)
        "comment_on_chapter" -> byPeople(note, Res.plurals.appInbox__rows__commented, chapter)
        "comment_reply" -> byPeople(note, Res.plurals.appInbox__rows__replied)
        "comment_reactions" -> byPeople(note, Res.plurals.appInbox__rows__reacted)
        else -> return null
    }
    val address = if (note.kind == "new_chapter") chapterAddress(note) else commentAddress(note)
    return NoteText(title, storyLine(note), address)
}

/** A new chapter's own title, which says more than its number. */
private fun publishedName(note: NoteAnswer): Words? =
    note.chapter?.title?.takeIf { it.isNotBlank() }?.let { Words.Plain(it) }

/** "chapter 3" or "the prologue"; the story's title once the chapter is gone. */
private fun chapterInTitle(note: NoteAnswer): Words {
    val chapter = note.chapter ?: return plain(note.story?.title)
    val isNumbered = chapter.kind == null || chapter.kind == NUMBERED_CHAPTER
    if (!isNumbered) return words(chapterNameInSentence(chapter.kind.orEmpty()))
    return words(Res.string.appInbox__rows__chapterNumber, plain((chapter.kindNumber ?: chapter.position).toString()))
}

private fun storyLine(note: NoteAnswer): Words? = note.story?.let { Words.Plain(it.title) }

private fun storyAddress(note: NoteAnswer): String? = note.story?.let { "/s/${it.slug}" }

private fun chapterAddress(note: NoteAnswer): String? =
    if (note.story == null || note.chapter == null) null else "/s/${note.story.slug}/${note.chapter.code}"

/**
 * The chapter at the comment, while the comment is up. The comment's own ID comes before its paragraph:
 * the app lists every comment of a chapter on one page, the ones on a paragraph too, and opens it at that one.
 */
private fun commentAddress(note: NoteAnswer): String? {
    val chapter = chapterAddress(note) ?: return null
    return when {
        note.commentId != null -> "$chapter#comment-${note.commentId}"
        note.commentPlace != null -> "$chapter#paragraph-${note.commentPlace.content}"
        else -> chapter
    }
}

// ---- People ----

/** Followers, answers in a forum and people who ask to join a space. */
private fun peopleNote(note: NoteAnswer): NoteText? = when (note.kind) {
    "new_follower" -> NoteText(
        byPeople(note, Res.plurals.appInbox__rows__following),
        address = note.actors.firstOrNull()?.let { "/u/${it.handle}" },
    )
    "forum_reply" -> NoteText(
        sentence(note, Words.Counted(Res.plurals.notifications__what__forumReply, peopleNamed(note), listOf(threadTitle(note)))),
        address = threadAddress(note),
    )
    "space_join_request" -> NoteText(
        sentence(note, Words.Counted(Res.plurals.notifications__what__spaceJoinRequest, peopleNamed(note), listOf(spaceName(note)))),
        address = spaceAddress(note, "#join-requests"),
    )
    else -> null
}

/** "inkwolf", "inkwolf and mircea.p" or "inkwolf, mircea.p and 10 others". */
private fun whoDidIt(note: NoteAnswer): Words {
    val names = note.actors.map { Words.Plain(coverWriterName(it.handle, it.displayName)) }
    val first = names.getOrNull(0) ?: return words(Res.string.notifications__who__someone)
    val second = names.getOrNull(1) ?: return first
    val others = note.actorCount - 2
    if (others <= 0) return words(Res.string.notifications__who__two, first, second)
    return Words.Counted(Res.plurals.notifications__who__many, others, listOf(first, second, plain(others.toString())))
}

/**
 * How many people the sentence names, so its verb agrees with them, like the website's peopleNamed() (S1-E18-20).
 * With one name left the verb stays singular, even when more people were counted.
 */
private fun peopleNamed(note: NoteAnswer): Int = if (note.actors.size < 2) 1 else maxOf(2, note.actorCount)

/** A short title that starts with the people; the number of them picks the verb in Romanian. */
private fun byPeople(note: NoteAnswer, text: PluralStringResource, vararg gaps: Words): Words =
    Words.Counted(text, peopleNamed(note), listOf(whoDidIt(note)) + gaps)

/** The people and then the website's words for what they did. */
private fun sentence(note: NoteAnswer, what: Words): Words = Words.Joined(listOf(whoDidIt(note), what), between = " ")

// ---- Stories ----

/** Something happened to a story as a whole. */
private fun storyNote(note: NoteAnswer): NoteText? {
    val story = plain(note.story?.title)
    return when (note.kind) {
        "story_finished" -> aboutStory(note, Res.plurals.notifications__what__storyFinished)
        "story_completed" -> aboutStory(note, Res.plurals.notifications__what__storyCompleted)
        "series_new_book" -> aboutStory(note, Res.plurals.notifications__what__seriesNewBook)
        "story_featured" -> fromUs(words(Res.string.notifications__what__storyFeatured, story), storyAddress(note))
        "comments_resumed" ->
            said(Res.string.notifications__who__story, words(Res.string.notifications__what__commentsResumed, story), storyAddress(note))
        else -> null
    }
}

/** What people did with a story, with its title in the sentence; the number of them picks the verb. */
private fun aboutStory(note: NoteAnswer, what: PluralStringResource) = NoteText(
    sentence(note, Words.Counted(what, peopleNamed(note), listOf(plain(note.story?.title)))),
    address = storyAddress(note),
)

// ---- The moderation team ----

/** Decisions, reports, appeals and what the team changed. */
private fun moderationNote(note: NoteAnswer): NoteText? = when (note.kind) {
    "moderation_decision" -> decisionNote(note)
    // The row never holds the words of the message; they show after opening it (S1-E10-41).
    "team_message" -> fromUs(words(Res.string.notifications__what__teamMessage), "/inbox?note=${note.id}")
    "report_outcome" -> fromModerators(words(reportOutcomeWords(note.outcome), plain(note.reportReference)), "/my-reports")
    "appeal_decided" -> fromModerators(
        words(appealOutcomeWords(note.appeal?.outcome), plain(note.appeal?.reference)),
        "/my-reports" + note.appeal?.let { "#${it.statementReference}" }.orEmpty(),
    )
    "moderator_mail_reply" -> fromModerators(
        words(Res.string.notifications__what__mailReply),
        "/moderator-mail" + note.mail?.let { "/${it.reference}" }.orEmpty(),
        note.mail?.subject,
    )
    "tag_rejected" -> fromModerators(
        words(Res.string.notifications__what__tagRejected, plain(note.story?.title)),
        storySettingsAddress(note) ?: "/write",
    )
    "story_changed_by_staff" -> fromModerators(storyChangeWords(note), storySettingsAddress(note), note.storyChange?.reasonText)
    "profile_changed_by_staff" -> fromModerators(
        words(Res.string.notifications__what__staffChangedProfile, words(accountDetailWords(note.profileChange?.detail))),
        "/settings",
        note.profileChange?.reason,
    )
    "teacher_badge_removed" -> fromModerators(words(Res.string.notifications__what__teacherBadgeRemoved), "/settings#teacher-badge")
    "age_check_decided" -> fromModerators(words(Res.string.notifications__what__ageCheckDecided), "/age-check")
    "age_check_18_invite" -> fromModerators(words(Res.string.notifications__what__ageCheck18Invite), "/age-check")
    "customisation_change_requested" -> changeRequestNote(note)
    else -> null
}

/** A decision about something the member posted. */
private fun decisionNote(note: NoteAnswer): NoteText {
    val statement = note.statement
    // Closed by the site itself, so no moderator is named (ADULT-18b).
    if (statement?.isAutomatic == true) {
        return fromUs(words(Res.string.notifications__automaticDecisions__hide), "/my-reports#${statement.reference}")
    }
    val what = if (note.decision == null && statement != null) {
        words(statementWords(statement.action))
    } else {
        words(decisionWords(note.decision), words(itemWords(note.item?.itemType)))
    }
    return fromModerators(what, statement?.let { "/my-reports#${it.reference}" } ?: note.item?.address)
}

/** A signature or a space's banner to change, with the reason that was given. */
private fun changeRequestNote(note: NoteAnswer): NoteText {
    val request = note.changeRequest
    val space = request?.space
    if (request?.item != "space_banner" || space == null) {
        return fromModerators(words(Res.string.notifications__what__signatureChangeRequested), "/settings#forum-signature", request?.reason)
    }
    val what = words(Res.string.notifications__what__bannerChangeRequested, plain(space.name))
    return fromModerators(what, "/spaces/${space.slug}/settings", request.reason)
}

/** What changed about a story: something shown again, or the settings by name. */
private fun storyChangeWords(note: NoteAnswer): Words {
    val story = note.story?.let { plain(it.title) } ?: words(Res.string.notifications__staffChangeFields__yourStory)
    val number = plain((note.chapter?.position ?: 0).toString())
    val fields = note.storyChange?.fields.orEmpty()
    return when {
        note.storyChange != null && "passage" in fields -> words(Res.string.notifications__what__staffPutBackPassage, number, story)
        "title" in fields -> words(Res.string.notifications__what__staffShowedTitle, story)
        "cover" in fields -> words(Res.string.notifications__what__staffShowedCover, story)
        note.storyChange?.after?.visibility != "shown" ->
            words(Res.string.notifications__what__staffChangedStory, fieldList(fields), story)
        note.chapter != null -> words(Res.string.notifications__what__staffShowedChapter, number, story)
        else -> words(Res.string.notifications__what__staffShowedStory, story)
    }
}

/** "the rating, the tags and the language". */
private fun fieldList(fields: List<String>): Words {
    val names = fields.map { words(storyFieldWords(it)) }
    if (names.isEmpty()) return words(Res.string.notifications__staffChangeFields__settings)
    if (names.size == 1) return names.single()
    return words(Res.string.notifications__staffChangeFields__list, Words.Joined(names.dropLast(1), ", "), names.last())
}

private fun storySettingsAddress(note: NoteAnswer): String? = note.story?.let { "/write/s/${it.slug}/settings" }

// ---- The account ----

/** What happened to the account, its badge and its data. */
private fun accountNote(note: NoteAnswer): NoteText? {
    val reference = plain(note.dataRequest?.reference)
    return when (note.kind) {
        "spotlight_consent_agreed" -> fromUs(words(Res.string.notifications__what__spotlightAgreed), "/settings#privacy")
        "spotlight_consent_withdrawn" -> fromUs(words(Res.string.notifications__what__spotlightWithdrawn), "/settings#privacy")
        "parental_consent_agreed" ->
            NoteText(byParent(Res.string.notifications__what__parentConsentAgreed), address = "/parent-consent")
        "parental_consent_withdrawn" ->
            NoteText(byParent(Res.string.notifications__what__parentConsentWithdrawn), address = "/parent-consent")
        "login_method_added" -> fromUs(words(Res.string.notifications__what__loginMethodAdded), "/settings#ways-to-log-in")
        "login_method_removed" -> fromUs(words(Res.string.notifications__what__loginMethodRemoved), "/settings#ways-to-log-in")
        "waitlist_admitted" -> fromUs(words(Res.string.notifications__what__waitlistAdmitted), "/discover")
        "account_unused_month", "account_unused_week", "account_unused_nudge" ->
            fromUs(words(Res.string.notifications__what__accountUnused), "/discover")
        "account_unused_closed" -> fromUs(words(Res.string.notifications__what__accountUnusedClosed), "/discover")
        "teacher_check_decided" -> fromUs(words(Res.string.notifications__what__teacherCheckDecided), "/settings#teacher-badge")
        "data_export_ready" -> fromUs(words(Res.string.notifications__what__dataExportReady), "/settings#download-my-data")
        "stories_export_ready" -> fromUs(words(Res.string.notifications__what__storiesExportReady), "/settings#download-my-stories")
        "data_request_confirm" ->
            fromUs(words(Res.string.notifications__what__dataRequestConfirm, reference), "/settings#data-requests")
        "data_request_extended" ->
            fromUs(words(Res.string.notifications__what__dataRequestExtended, reference), "/settings#data-requests")
        "data_request_copy_ready" ->
            fromUs(words(Res.string.notifications__what__dataRequestCopyReady, reference), "/settings#data-requests")
        "home_comment_invited" -> fromUs(words(Res.string.notifications__what__homeCommentInvited), "/#home-comment-invitation")
        "rank_reached" -> said(
            Res.string.notifications__who__rank,
            words(Res.string.notifications__what__rankReached, words(rankWords(note.writerRank))),
            note.ownHandle?.let { "/u/$it" },
        )
        else -> null
    }
}

/** "Your parent or guardian agreed. …" */
private fun byParent(what: StringResource): Words =
    Words.Joined(listOf(words(Res.string.notifications__who__parentOrGuardian), words(what)), between = " ")

// ---- Spaces, classes and forums ----

/** What happened in a space or a class. */
private fun spaceNote(note: NoteAnswer): NoteText? {
    val space = spaceName(note)
    return when (note.kind) {
        "space_join_approved" -> fromUs(words(Res.string.notifications__what__spaceJoinApproved, space), spaceAddress(note))
        "space_moderator_invited" ->
            NoteText(sentence(note, words(Res.string.notifications__what__spaceModeratorInvited, space)), address = spaceAddress(note))
        "space_handover_offered" ->
            NoteText(sentence(note, words(Res.string.notifications__what__spaceHandoverOffered, space)), address = spaceAddress(note))
        "class_archived" -> fromUs(words(Res.string.notifications__what__classArchived, space), spaceAddress(note, "/certificates"))
        "class_competition_won" -> fromUs(words(Res.string.notifications__what__classCompetitionWon, space), spaceAddress(note))
        "class_readers_choice" -> fromUs(words(Res.string.notifications__what__classReadersChoice, space), spaceAddress(note))
        "class_competition_results" -> fromUs(words(Res.string.notifications__what__classCompetitionResults, space), spaceAddress(note))
        else -> null
    }
}

private fun spaceName(note: NoteAnswer): Words = plain(note.space?.name)

private fun spaceAddress(note: NoteAnswer, part: String = ""): String? = note.space?.let { "/spaces/${it.slug}$part" }

private fun threadTitle(note: NoteAnswer): Words = plain(note.forumThread?.title)

private fun threadAddress(note: NoteAnswer): String? = note.forumThread?.let { "/forums/${it.forumSlug}/${it.number}" }

// ---- Reminders and certificates ----

/** What the member asked to be reminded of, and new certificates. */
private fun reminderNote(note: NoteAnswer, language: String): NoteText? = when (note.kind) {
    // The only notice about schoolwork: that it is due (S1-E16-23).
    "assignment_due" -> reminder(words(Res.string.notifications__what__assignmentDue, threadTitle(note)), threadAddress(note))
    "landing_entries_open" -> note.landingPage.let { page ->
        if (page == null) reminder(words(Res.string.notifications__what__landingEntriesOpenGone), null)
        else reminder(words(Res.string.notifications__what__landingEntriesOpen, page.title(language)), "/c/${page.slug}")
    }
    "live_session_soon" -> liveSessionNote(note.liveSession, language)
    "reading_reminder" ->
        said(Res.string.notifications__who__yourLibrary, words(Res.string.notifications__what__readingReminder), "/library#reading-days")
    "certificate_issued" -> fromUs(certificateWords(note, language), "/certificates")
    else -> null
}

private fun liveSessionNote(session: NoteLiveSession?, language: String): NoteText {
    val startsAt = session?.startsAt?.let { Instant.parseOrNull(it) }
    if (session == null || startsAt == null) return reminder(words(Res.string.notifications__what__liveSessionSoonGone), null)
    val title = plain(if (language == "ro") session.titleRo else session.titleEn)
    return reminder(words(Res.string.notifications__what__liveSessionSoon, title, Words.ClockTime(startsAt)), "/hub#hub-sessions")
}

/** Names the class, the contest's page or neither. */
private fun certificateWords(note: NoteAnswer, language: String): Words = when {
    note.space != null -> words(Res.string.notifications__what__certificateIssued, plain(note.space.name))
    note.landingPage != null -> words(Res.string.notifications__what__contestCertificateIssued, note.landingPage.title(language))
    else -> words(Res.string.notifications__what__certificateIssuedPlain)
}

private fun NoteLandingPage.title(language: String): Words = plain(if (language == "ro") titleRo else titleEn)

// ---- Who says it ----

/** [what] as the title, with who says it under it, or the [reason] that was given. */
private fun said(who: StringResource, what: Words, address: String?, reason: String? = null): NoteText {
    val line = reason?.takeIf { it.isNotBlank() }?.let { Words.Plain(it) } ?: Words.AsTitle(words(who))
    return NoteText(Words.AsTitle(what), line, address)
}

private fun fromModerators(what: Words, address: String?, reason: String? = null): NoteText =
    said(Res.string.notifications__who__moderationTeam, what, address, reason)

private fun fromUs(what: Words, address: String?): NoteText =
    // The name keeps its small letter, as everywhere.
    NoteText(Words.AsTitle(what), plain(GhemotocBrand.productName), address)

private fun reminder(what: Words, address: String?): NoteText = said(Res.string.notifications__who__reminder, what, address)
