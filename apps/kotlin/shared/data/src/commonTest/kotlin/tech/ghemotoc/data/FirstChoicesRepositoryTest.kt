/*
 * Tests the first choices after joining (S1-E16-37; story S1-E2-06 on the website).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertTrue

private const val MINE =
    """{"outcome":"ok","is_due":true,"has_handle":true,"age_band":"16_to_17","country_code":"RO","read_categories":["poetry"]}"""
private const val COUNTIES =
    """[{"code":"RO-CJ","country_code":"RO","name_ro":"Cluj","name_en":"Cluj"},{"code":"SE-AB","country_code":"SE","name_ro":"Stockholm","name_en":"Stockholm"}]"""

/** The regions table, or no connection. */
private class Regions(private val text: String?) : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        text?.let { DataResult.Success(DataJson.decodeFromString(ListSerializer(row), it)) } ?: DataResult.Failure(DataProblem.Offline)

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)
}

class FirstChoicesRepositoryTest {
    private val answers = mapOf(
        "my_onboarding" to MINE,
        "onboarding_topics" to """[{"tag_id":"t1","name":"Dragons"}]""",
        "save_my_preferences" to "",
    )

    @Test
    fun thePageHasTheChoicesTheTopicsAndOnlyTheOwnCountrysCounties() = runTest {
        val calls = DatabaseByName(answers)
        val page = assertIs<DataResult.Success<ChoicesPage>>(FirstChoicesRepository(calls, Regions(COUNTIES)).page("en")).value
        assertEquals(listOf("RO-CJ"), page.counties.map { it.code })
        assertEquals(listOf(Topic("t1", "Dragons")), page.topics)
        assertTrue(page.mine.isTeen && page.mine.isUnder18)
    }

    @Test
    fun missingCountiesAndTopicsLeaveTheRestToChoose() = runTest {
        val calls = DatabaseByName(mapOf("my_onboarding" to MINE))
        val page = assertIs<DataResult.Success<ChoicesPage>>(FirstChoicesRepository(calls, Regions(null)).page("en")).value
        assertTrue(page.counties.isEmpty() && page.topics.isEmpty())
        assertEquals(setOf("poetry"), page.mine.readCategories)
    }

    @Test
    fun theLikesAreSavedTogether() = runTest {
        val calls = DatabaseByName(answers)
        val likes = FirstChoices(readCategories = setOf("poetry"), topicTagIds = setOf("t1"))
        assertEquals(DataResult.Success(Unit), FirstChoicesRepository(calls, Regions(null)).saveLikes(likes))
        assertEquals(
            """{"read_categories":["poetry"],"topic_tag_ids":["t1"],"write_categories":[]}""",
            calls.sentArgs["save_my_preferences"].toString(),
        )
    }
}
