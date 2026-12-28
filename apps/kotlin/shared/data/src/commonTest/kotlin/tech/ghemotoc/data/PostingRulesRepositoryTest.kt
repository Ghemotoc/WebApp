/* What the apps check before a member's words go out (S1-E16-36). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest

class PostingRulesRepositoryTest {
    private val nothing = PreparedTables(emptyMap())

    @Test
    fun theLimitsAreTheOnesInSettings() = runTest {
        val rows = """[{"key":"comment_max_characters","value":2000},{"key":"paragraph_comment_max_characters","value":"400"}]"""
        val rules = PostingRulesRepository(FakeDatabaseCalls(), PreparedTables(mapOf("settings" to rows)))
        assertEquals(CommentLimits(chapter = 2000, paragraph = 400), rules.commentLimits())
    }

    @Test
    fun withoutAnAnswerNothingStandsInTheWay() = runTest {
        val rules = PostingRulesRepository(FakeDatabaseCalls(problem = DataProblem.Offline), nothing)
        assertEquals(CommentLimits(), rules.commentLimits())
        assertEquals(emptyList(), rules.nudgePhrases())
        assertFalse(rules.needsRules())
    }

    @Test
    fun thePhrasesOfEveryListAreRead() = runTest {
        val tables = PreparedTables(mapOf("comment_nudge_words" to """[{"phrase":"shut up"},{"phrase":"taci"}]"""))
        assertEquals(listOf("shut up", "taci"), PostingRulesRepository(FakeDatabaseCalls(), tables).nudgePhrases())
    }

    @Test
    fun aMemberWhoNeedsTheRulesIsAskedForByTheDatabase() = runTest {
        val calls = FakeDatabaseCalls("true")
        assertTrue(PostingRulesRepository(calls, nothing).needsRules())
        assertEquals(listOf("needs_rules_walkthrough"), calls.names)
    }
}
