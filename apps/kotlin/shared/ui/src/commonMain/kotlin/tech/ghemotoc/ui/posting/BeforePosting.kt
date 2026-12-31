/*
 * The questions between a member's typed words and sending them (S1-E16-36; on the website
 * useRulesWalkthrough.ts, useKindWordsNudge.ts and usePersonalDetailsCheck.ts, in this order):
 * the short rules before a first comment under 18, words that can hurt, and contact details.
 * Who calls it: CommentsLoader. Forum posts and messages can take it as it is.
 * What it calls next, through AccountPostingChecks: PostingRulesRepository, HelpRepository for the rules' cards,
 * MemberSettingsRepository for the member's own switch, findPersonalDetails().
 *
 * No question ever blocks: each has a way to send, and what can't be read isn't asked.
 */
package tech.ghemotoc.ui.posting

import tech.ghemotoc.core.rules.findPersonalDetails
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.HelpPage

/** The rules' cards are help pages with this in front of their number. */
private const val RULES_CARD_PREFIX = "rules-walkthrough-"

/** What to ask before the words go out. */
sealed interface PostingQuestion {
    /** The short rules. @property cards in their order. */
    data class Rules(val cards: List<HelpPage>) : PostingQuestion

    /** Some of the words can hurt. */
    data object KindWords : PostingQuestion

    /** The words look like contact details. */
    data object ContactDetails : PostingQuestion
}

/** What the questions are based on. */
interface PostingChecks {
    /** The short rules, for a member who still needs to see them; none for everyone else. */
    suspend fun rulesCards(): List<HelpPage>

    /** The member read the rules or skipped them. */
    suspend fun finishRules()

    /** The phrases that can hurt, in every language. */
    suspend fun nudgePhrases(): List<String>

    /** The member's own switch for contact details. */
    suspend fun checksDetails(): Boolean
}

/** The questions for one field. */
class BeforePosting(private val checks: PostingChecks) {
    private var acceptedText: String? = null
    private val accepted = mutableSetOf<PostingQuestion>()

    /** What to ask about [text], or null when it can go. */
    suspend fun questionFor(text: String): PostingQuestion? {
        // New words are a new question.
        if (text != acceptedText) accepted.clear()
        val cards = checks.rulesCards()
        if (cards.isNotEmpty()) return PostingQuestion.Rules(cards)
        val isUnkind = PostingQuestion.KindWords !in accepted && hasUnkindWords(text, checks.nudgePhrases())
        if (isUnkind) return PostingQuestion.KindWords
        val hasDetails = PostingQuestion.ContactDetails !in accepted && findPersonalDetails(text).isNotEmpty()
        return if (hasDetails && checks.checksDetails()) PostingQuestion.ContactDetails else null
    }

    /** The member sends [text] as it is, so [question] isn't asked about it again. */
    fun accept(question: PostingQuestion, text: String) {
        if (text != acceptedText) accepted.clear()
        acceptedText = text
        accepted.add(question)
    }

    /** The member read the rules or skipped them. */
    suspend fun finishRules() = checks.finishRules()
}

/** The checks over the app's own database. @param language of the rules' cards. */
class AccountPostingChecks(private val backend: GhemotocBackend, private val language: String) : PostingChecks {
    private val rules = backend.postingRules
    private var isDoneWithRules = false

    override suspend fun rulesCards(): List<HelpPage> {
        if (isDoneWithRules) return emptyList()
        if (!rules.needsRules()) {
            // The answer "no" is asked for once.
            isDoneWithRules = true
            return emptyList()
        }
        val pages = (backend.help.read(language) as? DataResult.Success)?.value?.pages.orEmpty()
        return pages.filter { it.key.startsWith(RULES_CARD_PREFIX) }.sortedBy { it.key }
    }

    /** If this can't be saved, the rules come back another day. */
    override suspend fun finishRules() {
        isDoneWithRules = true
        rules.finishRules()
    }

    override suspend fun nudgePhrases(): List<String> = rules.nudgePhrases()

    /** On unless the member turned it off. */
    override suspend fun checksDetails(): Boolean =
        (backend.memberSettings.privacy() as? DataResult.Success)?.value?.checksPersonalDetails ?: true
}
