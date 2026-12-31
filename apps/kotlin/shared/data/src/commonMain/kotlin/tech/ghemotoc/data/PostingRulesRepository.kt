/*
 * What the apps check before a member's words go out: the longest comment, the words the kind-words
 * question looks for and the short rules for members under 18 (S1-E16-36; on the website
 * useCommentLimit.ts, nudgeWords.ts and rulesWalkthrough.ts).
 * Who calls it: the comments of a chapter, through GhemotocBackend.postingRules.
 * What it calls next: the settings and comment_nudge_words tables, and two database functions.
 *
 * The lists stay in memory while the app runs, so a comment waits for them once. What was typed is
 * compared on the phone and never sent for it (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.FinishRulesWalkthroughRpc
import tech.ghemotoc.core.database.NeedsRulesWalkthroughRpc

/** The settings with the limits. */
private const val CHAPTER_LIMIT = "comment_max_characters"
private const val PARAGRAPH_LIMIT = "paragraph_comment_max_characters"

/**
 * How long a comment may be.
 *
 * @property chapter characters for a comment on the whole chapter; @property paragraph for one on a
 * paragraph and the replies under it. These stand in while the settings can't be read; the database
 * has the last word.
 */
data class CommentLimits(val chapter: Int = 3000, val paragraph: Int = 500)

/** One row of the settings. */
@Serializable
private data class LimitRow(val key: String, val value: JsonElement? = null)

/** One phrase of the kind-words lists. */
@Serializable
private data class PhraseRow(val phrase: String)

/** Reads the rules, and keeps those that are the same for everyone. */
class PostingRulesRepository internal constructor(private val calls: DatabaseCalls, private val tables: TableReads) {
    private var keptLimits: CommentLimits? = null
    private var keptPhrases: List<String>? = null

    /** The longest comments staff allow now. */
    suspend fun commentLimits(): CommentLimits {
        keptLimits?.let { return it }
        val rows = tables.rows("settings", "key,value", LimitRow.serializer())
        val values = (rows as? DataResult.Success)?.value ?: return CommentLimits()
        val numbers = values.associate { it.key to (it.value as? JsonPrimitive)?.content?.toIntOrNull() }
        val decided = CommentLimits()
        return CommentLimits(numbers[CHAPTER_LIMIT] ?: decided.chapter, numbers[PARAGRAPH_LIMIT] ?: decided.paragraph)
            .also { keptLimits = it }
    }

    /** The phrases of every language's list; none when they can't be read, so a comment still goes out. */
    suspend fun nudgePhrases(): List<String> {
        keptPhrases?.let { return it }
        val rows = tables.rows("comment_nudge_words", "phrase", PhraseRow.serializer())
        val phrases = (rows as? DataResult.Success)?.value ?: return emptyList()
        return phrases.map { it.phrase }.also { keptPhrases = it }
    }

    /** True for a member under 18 who hasn't seen the short rules; false when nobody can say. */
    suspend fun needsRules(): Boolean =
        (calls.call(NeedsRulesWalkthroughRpc.NAME, null, NeedsRulesWalkthroughRpc.result) as? DataResult.Success)?.value == true

    /** The member read the rules or skipped them, so they don't come again. */
    suspend fun finishRules(): DataResult<Unit> =
        calls.call(FinishRulesWalkthroughRpc.NAME, null, FinishRulesWalkthroughRpc.result)
}
