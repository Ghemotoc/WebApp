/*
 * Tests how a chapter's plan is read and what each change sends (S1-E16-41).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals

private const val PLAN = """{"outcome":"ok","plan":{"kind":"chapter","planning_status":"drafting","pov_character_id":null,
  "pov_is_narrator":true,"act_id":"a1","word_target":2000,"world_date":"","world_sort":4.5,"location":"","summary":"A radio.",
  "updated_at":"2026-12-28T12:00:00Z"},"present":["c1"],
  "scenes":[{"id":"s1","position":1,"title":"The lodge","pov_character_id":"c1","status":"idea","summary":""}],
  "characters":[{"id":"c1","name":"Ana"}],"acts":[{"id":"a1","name":"The lift","position":1}]}"""

class ChapterPlanRepositoryTest {
    private val calls = FakeDatabaseCalls("""{"outcome":"ok","id":"s9","position":2}""")
    private val plans = ChapterPlanRepository(calls)

    /** The changes the last call sent. */
    private fun sentChanges() = calls.sentArgs.last()!!.getValue("changes").jsonObject

    @Test
    fun aPlanIsReadWithItsScenesAndLists() = runTest {
        val read = (ChapterPlanRepository(FakeDatabaseCalls(PLAN)).plan("ch4") as DataResult.Success).value
        assertEquals(Teller.Narrator, read.plan.teller)
        assertEquals(4.5, read.plan.worldSort)
        assertEquals("c1", read.scenes.single().povCharacterId)
        assertEquals(listOf("c1"), read.presentIds)
    }

    @Test
    fun aChapterHasOneTellerAtATime() = runTest {
        plans.change("ch4", PlanChange.ToldBy(Teller.Narrator))
        assertEquals("", sentChanges().getValue("pov_character_id").jsonPrimitive.content)
        assertEquals("true", sentChanges().getValue("pov_is_narrator").jsonPrimitive.content)
        plans.change("ch4", PlanChange.ToldBy(Teller.Character("c1")))
        assertEquals("c1", sentChanges().getValue("pov_character_id").jsonPrimitive.content)
        assertEquals("false", sentChanges().getValue("pov_is_narrator").jsonPrimitive.content)
    }

    @Test
    fun anEmptyNumberIsSentAsNullSoTheDatabaseClearsIt() = runTest {
        plans.change("ch4", PlanChange.WordTarget(null))
        assertEquals(mapOf("word_target" to JsonNull), sentChanges().toMap())
        plans.change("ch4", PlanChange.WordTarget(2000))
        assertEquals("2000", sentChanges().getValue("word_target").jsonPrimitive.content)
    }

    @Test
    fun aSceneIsSavedWithoutItsPlace() = runTest {
        plans.saveScene(ChapterScene("s1", position = 3, title = "The lodge", status = "done"))
        assertEquals(setOf("title", "pov_character_id", "status", "summary"), sentChanges().keys)
        assertEquals("s9", (plans.addScene("ch4", "The roof") as DataResult.Success).value)
    }
}
