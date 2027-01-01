/*
 * Decisions and reports in words (S1-E16-37; on the website src/features/statements/lib/statementText.ts).
 * Who calls it: ReportsScreen, DecisionScreen and SentReportScreen.
 * What it calls next: the website's own texts (statements.json). DecisionModelTest covers it.
 *
 * The database keeps kinds as words. One this version of the app doesn't know gets the general words,
 * never the words of another kind: a decision must say what really happened (DSA art. 17).
 */
package tech.ghemotoc.ui.decisions

import androidx.compose.runtime.Composable
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.Decision
import tech.ghemotoc.data.SentReport
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.statements__decisions__decidedAutomatically
import tech.ghemotoc.ui.resources.statements__decisions__did__ai_label_added
import tech.ghemotoc.ui.resources.statements__decisions__did__ban
import tech.ghemotoc.ui.resources.statements__decisions__did__banCanEnd
import tech.ghemotoc.ui.resources.statements__decisions__did__contest_disqualified
import tech.ghemotoc.ui.resources.statements__decisions__did__cover_hidden
import tech.ghemotoc.ui.resources.statements__decisions__did__hide
import tech.ghemotoc.ui.resources.statements__decisions__did__public_note
import tech.ghemotoc.ui.resources.statements__decisions__did__rating_raised
import tech.ghemotoc.ui.resources.statements__decisions__did__remove
import tech.ghemotoc.ui.resources.statements__decisions__did__reporting_pause
import tech.ghemotoc.ui.resources.statements__decisions__did__reporting_pauseNoDate
import tech.ghemotoc.ui.resources.statements__decisions__did__restrict
import tech.ghemotoc.ui.resources.statements__decisions__did__suspend
import tech.ghemotoc.ui.resources.statements__decisions__did__suspendNoDate
import tech.ghemotoc.ui.resources.statements__decisions__did__title_hidden
import tech.ghemotoc.ui.resources.statements__decisions__did__warn
import tech.ghemotoc.ui.resources.statements__decisions__earlierText
import tech.ghemotoc.ui.resources.statements__decisions__foundAutomatically
import tech.ghemotoc.ui.resources.statements__decisions__foundByPerson
import tech.ghemotoc.ui.resources.statements__decisions__machineTranslated
import tech.ghemotoc.ui.resources.statements__decisions__noFacts
import tech.ghemotoc.ui.resources.statements__decisions__ruleAge
import tech.ghemotoc.ui.resources.statements__decisions__ruleLaw
import tech.ghemotoc.ui.resources.statements__decisions__ruleTerms
import tech.ghemotoc.ui.resources.statements__decisions__rules__age_rules
import tech.ghemotoc.ui.resources.statements__decisions__rules__authority_order
import tech.ghemotoc.ui.resources.statements__decisions__rules__child_sexual_content
import tech.ghemotoc.ui.resources.statements__decisions__rules__community_rules
import tech.ghemotoc.ui.resources.statements__decisions__rules__contest_rules
import tech.ghemotoc.ui.resources.statements__decisions__rules__copied_published_work
import tech.ghemotoc.ui.resources.statements__decisions__rules__copyright
import tech.ghemotoc.ui.resources.statements__decisions__rules__harassment
import tech.ghemotoc.ui.resources.statements__decisions__rules__hate
import tech.ghemotoc.ui.resources.statements__decisions__rules__illegal_content
import tech.ghemotoc.ui.resources.statements__decisions__rules__insults
import tech.ghemotoc.ui.resources.statements__decisions__rules__other
import tech.ghemotoc.ui.resources.statements__decisions__rules__picture_check
import tech.ghemotoc.ui.resources.statements__decisions__rules__rating_rules
import tech.ghemotoc.ui.resources.statements__decisions__rules__self_harm
import tech.ghemotoc.ui.resources.statements__decisions__rules__spam
import tech.ghemotoc.ui.resources.statements__decisions__rules__terrorism
import tech.ghemotoc.ui.resources.statements__decisions__rules__threat_to_minor
import tech.ghemotoc.ui.resources.statements__decisions__rules__undisclosed_ai
import tech.ghemotoc.ui.resources.statements__decisions__titles__ai_label_added
import tech.ghemotoc.ui.resources.statements__decisions__titles__ban
import tech.ghemotoc.ui.resources.statements__decisions__titles__contest_disqualified
import tech.ghemotoc.ui.resources.statements__decisions__titles__cover_hidden
import tech.ghemotoc.ui.resources.statements__decisions__titles__hide
import tech.ghemotoc.ui.resources.statements__decisions__titles__public_note
import tech.ghemotoc.ui.resources.statements__decisions__titles__rating_raised
import tech.ghemotoc.ui.resources.statements__decisions__titles__remove
import tech.ghemotoc.ui.resources.statements__decisions__titles__reporting_pause
import tech.ghemotoc.ui.resources.statements__decisions__titles__restrict
import tech.ghemotoc.ui.resources.statements__decisions__titles__suspend
import tech.ghemotoc.ui.resources.statements__decisions__titles__title_hidden
import tech.ghemotoc.ui.resources.statements__decisions__titles__warn
import tech.ghemotoc.ui.resources.statements__page__title
import tech.ghemotoc.ui.resources.statements__reports__explain__acted
import tech.ghemotoc.ui.resources.statements__reports__explain__no_action
import tech.ghemotoc.ui.resources.statements__reports__explain__removed
import tech.ghemotoc.ui.resources.statements__reports__explain__waiting
import tech.ghemotoc.ui.resources.statements__reports__reasons__child_sexual_content
import tech.ghemotoc.ui.resources.statements__reports__reasons__copied_published_work
import tech.ghemotoc.ui.resources.statements__reports__reasons__copyright
import tech.ghemotoc.ui.resources.statements__reports__reasons__harassment
import tech.ghemotoc.ui.resources.statements__reports__reasons__hate
import tech.ghemotoc.ui.resources.statements__reports__reasons__illegal_content
import tech.ghemotoc.ui.resources.statements__reports__reasons__insults
import tech.ghemotoc.ui.resources.statements__reports__reasons__other
import tech.ghemotoc.ui.resources.statements__reports__reasons__self_harm
import tech.ghemotoc.ui.resources.statements__reports__reasons__spam
import tech.ghemotoc.ui.resources.statements__reports__reasons__terrorism
import tech.ghemotoc.ui.resources.statements__reports__reasons__threat_to_minor
import tech.ghemotoc.ui.resources.statements__reports__reasons__undisclosed_ai
import tech.ghemotoc.ui.resources.statements__reports__status__acted
import tech.ghemotoc.ui.resources.statements__reports__unknownItem
import tech.ghemotoc.ui.resources.statements__reports__status__no_action
import tech.ghemotoc.ui.resources.statements__reports__status__removed
import tech.ghemotoc.ui.resources.statements__reports__status__waiting

/** The kinds of decision that last until a day. */
private val timedActions = setOf("suspend", "reporting_pause")

/** What was done, as a title. */
private val decisionTitles: Map<String, StringResource> = mapOf(
    "hide" to Res.string.statements__decisions__titles__hide,
    "remove" to Res.string.statements__decisions__titles__remove,
    "restrict" to Res.string.statements__decisions__titles__restrict,
    "warn" to Res.string.statements__decisions__titles__warn,
    "suspend" to Res.string.statements__decisions__titles__suspend,
    "ban" to Res.string.statements__decisions__titles__ban,
    "public_note" to Res.string.statements__decisions__titles__public_note,
    "reporting_pause" to Res.string.statements__decisions__titles__reporting_pause,
    "rating_raised" to Res.string.statements__decisions__titles__rating_raised,
    "ai_label_added" to Res.string.statements__decisions__titles__ai_label_added,
    "title_hidden" to Res.string.statements__decisions__titles__title_hidden,
    "cover_hidden" to Res.string.statements__decisions__titles__cover_hidden,
    "contest_disqualified" to Res.string.statements__decisions__titles__contest_disqualified,
)

/** What a decision changes for the member; the two timed ones need their day. */
private val whatWeDid: Map<String, StringResource> = mapOf(
    "hide" to Res.string.statements__decisions__did__hide,
    "remove" to Res.string.statements__decisions__did__remove,
    "restrict" to Res.string.statements__decisions__did__restrict,
    "warn" to Res.string.statements__decisions__did__warn,
    "ban" to Res.string.statements__decisions__did__ban,
    "public_note" to Res.string.statements__decisions__did__public_note,
    "rating_raised" to Res.string.statements__decisions__did__rating_raised,
    "ai_label_added" to Res.string.statements__decisions__did__ai_label_added,
    "title_hidden" to Res.string.statements__decisions__did__title_hidden,
    "cover_hidden" to Res.string.statements__decisions__did__cover_hidden,
    "contest_disqualified" to Res.string.statements__decisions__did__contest_disqualified,
)

/** The rule a decision rests on. */
private val ruleNames: Map<String, StringResource> = mapOf(
    "illegal_content" to Res.string.statements__decisions__rules__illegal_content,
    "harassment" to Res.string.statements__decisions__rules__harassment,
    "insults" to Res.string.statements__decisions__rules__insults,
    "self_harm" to Res.string.statements__decisions__rules__self_harm,
    "child_sexual_content" to Res.string.statements__decisions__rules__child_sexual_content,
    "threat_to_minor" to Res.string.statements__decisions__rules__threat_to_minor,
    "terrorism" to Res.string.statements__decisions__rules__terrorism,
    "hate" to Res.string.statements__decisions__rules__hate,
    "spam" to Res.string.statements__decisions__rules__spam,
    "copyright" to Res.string.statements__decisions__rules__copyright,
    "copied_published_work" to Res.string.statements__decisions__rules__copied_published_work,
    "undisclosed_ai" to Res.string.statements__decisions__rules__undisclosed_ai,
    "other" to Res.string.statements__decisions__rules__other,
    "authority_order" to Res.string.statements__decisions__rules__authority_order,
    "picture_check" to Res.string.statements__decisions__rules__picture_check,
    "community_rules" to Res.string.statements__decisions__rules__community_rules,
    "rating_rules" to Res.string.statements__decisions__rules__rating_rules,
    "contest_rules" to Res.string.statements__decisions__rules__contest_rules,
    "age_rules" to Res.string.statements__decisions__rules__age_rules,
)

/** Why something was reported. */
private val reasonNames: Map<String, StringResource> = mapOf(
    "illegal_content" to Res.string.statements__reports__reasons__illegal_content,
    "harassment" to Res.string.statements__reports__reasons__harassment,
    "insults" to Res.string.statements__reports__reasons__insults,
    "self_harm" to Res.string.statements__reports__reasons__self_harm,
    "child_sexual_content" to Res.string.statements__reports__reasons__child_sexual_content,
    "threat_to_minor" to Res.string.statements__reports__reasons__threat_to_minor,
    "terrorism" to Res.string.statements__reports__reasons__terrorism,
    "hate" to Res.string.statements__reports__reasons__hate,
    "spam" to Res.string.statements__reports__reasons__spam,
    "copyright" to Res.string.statements__reports__reasons__copyright,
    "copied_published_work" to Res.string.statements__reports__reasons__copied_published_work,
    "undisclosed_ai" to Res.string.statements__reports__reasons__undisclosed_ai,
    "other" to Res.string.statements__reports__reasons__other,
)

/** The title of a decision. */
@Composable
internal fun titleOf(decision: Decision): String =
    stringResource(decisionTitles[decision.action] ?: Res.string.statements__page__title)

/** What was done and what still works, or null for a kind this version doesn't know. */
@Composable
internal fun whatWeDid(decision: Decision): String? {
    if (decision.banCanEnd) return stringResource(Res.string.statements__decisions__did__banCanEnd)
    if (decision.action !in timedActions) return whatWeDid[decision.action]?.let { stringResource(it) }
    val isSuspension = decision.action == "suspend"
    val end = dayText(decision.restrictionEndsAt)
        ?: return stringResource(
            if (isSuspension) Res.string.statements__decisions__did__suspendNoDate else Res.string.statements__decisions__did__reporting_pauseNoDate,
        )
    val words = if (isSuspension) Res.string.statements__decisions__did__suspend else Res.string.statements__decisions__did__reporting_pause
    return stringResource(words, end)
}

/** The rule, and where it stands: the law, the Terms or the community guidelines. */
@Composable
internal fun ruleOf(decision: Decision): String {
    val rule = stringResource(ruleNames[decision.groundKey] ?: Res.string.statements__decisions__rules__community_rules)
    val place = when {
        // The age rules stand in the Terms, not in the community guidelines (S1-E2-32).
        decision.groundKey == "age_rules" -> Res.string.statements__decisions__ruleAge
        decision.ground == "law" -> Res.string.statements__decisions__ruleLaw
        else -> Res.string.statements__decisions__ruleTerms
    }
    return stringResource(place, rule)
}

/** How it was found, and what machines did (DSA art. 17(3)(c)). */
@Composable
internal fun howFound(decision: Decision): String {
    if (decision.wasDecidedAutomatically) return stringResource(Res.string.statements__decisions__decidedAutomatically)
    val found = stringResource(
        if (decision.wasFoundAutomatically) Res.string.statements__decisions__foundAutomatically else Res.string.statements__decisions__foundByPerson,
    )
    return if (decision.wasTranslated) "$found ${stringResource(Res.string.statements__decisions__machineTranslated)}" else found
}

/** The moderator's words, then the member's own earlier words the decision is about. */
@Composable
internal fun reasonsOf(decision: Decision): String {
    val facts = decision.facts ?: stringResource(Res.string.statements__decisions__noFacts)
    val words = decision.keptTextWords
    val day = dayText(decision.keptTextAt)
    if (words == null || day == null) return facts
    return facts + "\n" + stringResource(Res.string.statements__decisions__earlierText, day, words)
}

/** What was reported, in a few words. */
@Composable
internal fun nameOf(report: SentReport): String =
    report.itemSummary ?: stringResource(Res.string.statements__reports__unknownItem)

/** Why the member reported it. */
@Composable
internal fun reasonOf(report: SentReport): String =
    stringResource(reasonNames[report.reason] ?: Res.string.statements__reports__reasons__other)

/** How a report stands, in a few words and in a sentence. */
enum class ReportState(val status: StringResource, val meaning: StringResource) {
    Waiting(Res.string.statements__reports__status__waiting, Res.string.statements__reports__explain__waiting),
    Removed(Res.string.statements__reports__status__removed, Res.string.statements__reports__explain__removed),
    Acted(Res.string.statements__reports__status__acted, Res.string.statements__reports__explain__acted),
    NoAction(Res.string.statements__reports__status__no_action, Res.string.statements__reports__explain__no_action),
}

/** The state of [report]; one without an outcome is still waiting. */
fun stateOf(report: SentReport): ReportState = when (report.outcome.takeIf { report.isDecided == true }) {
    "removed" -> ReportState.Removed
    "acted" -> ReportState.Acted
    "no_action" -> ReportState.NoAction
    else -> ReportState.Waiting
}

/** A day in words, or null when there is none. @param moment ISO 8601. */
@Composable
internal fun dayText(moment: String?): String? = moment?.let { Instant.parseOrNull(it) }?.let { longDate(it) }
