/*
 * Tests how the Atlas and series answers are read and what each change sends (S1-E16-28).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals

private const val CAST = """{"outcome":"ok","story":{"id":"s1","slug":"stairwell","title":"Stairwell"},
  "characters":[{"id":"c1","name":"Ana","role":"protagonist","gender":null,"picture":null,
    "sheet":{"summary":"Keeps the keys","voice":""},"first_appearance":"ch1","from_series":false}],
  "relationships":[{"id":"r1","from":"c1","to":"c2","kind":"cousin_of","custom_label":"","reverse_label":"",
    "cousin_degree":2,"cousin_removed":null,"note":"Only for the writer"}],
  "chapters":[{"code":"ch1","position":1,"title":"Block C"}]}"""

private const val SEARCH = """{"outcome":"ok","results":[
  {"kind":"entry","ref":"e1","title":"The lift","chapter":null,"number":null,"snippet":"x"},
  {"kind":"character","ref":"c1","title":"Ana"},{"kind":"idea","ref":"i1","title":"Who has the key?"},
  {"kind":"chapter","ref":"ch1","title":"Block C","number":1},{"kind":"chapter","ref":"ch1","title":"Block C","number":1}]}"""

class AtlasRepositoryTest {
    private fun <T> valueOf(answer: DataResult<T>): T = (answer as DataResult.Success).value

    private fun problemOf(answer: DataResult<*>): DataProblem = (answer as DataResult.Failure).problem

    @Test
    fun aCastIsReadWithItsEmptyLinesLeftOut() = runTest {
        val cast = valueOf(AtlasRepository(FakeDatabaseCalls(CAST)).cast("stairwell"))
        val ana = cast.characters.single()
        assertEquals("Keeps the keys", ana.summary)
        assertEquals(null, ana.detail("voice"))
        assertEquals(2, cast.relationships.single().cousinDegree)
    }

    @Test
    fun anAnswerThatIsNotOkSaysWhy() = runTest {
        assertEquals(DataProblem.NotFound, problemOf(AtlasRepository(FakeDatabaseCalls("""{"outcome":"not_found"}""")).world("x")))
        assertEquals(DataProblem.NotAllowed, problemOf(AtlasRepository(FakeDatabaseCalls("""{"outcome":"not_active"}""")).addAct("x", "One")))
        assertEquals(DataProblem.Unknown, problemOf(AtlasRepository(FakeDatabaseCalls("null")).notes("x")))
        assertEquals(DataProblem.ServerError, problemOf(AtlasRepository(FakeDatabaseCalls("""{"outcome":"ok","items":3}""")).notes("x")))
        assertEquals(DataProblem.Offline, problemOf(AtlasRepository(FakeDatabaseCalls(problem = DataProblem.Offline)).cast("x")))
    }

    @Test
    fun mentionsLeaveOutTheEntryItselfAndPlacesWithoutAPage() = runTest {
        val calls = FakeDatabaseCalls(SEARCH)
        val found = valueOf(AtlasRepository(calls).mentionsOf("stairwell", "e1", "The lift"))
        assertEquals(listOf("c1", "ch1"), found.map { it.ref })
        assertEquals("[[The lift]]", calls.sentArgs.single()!!.getValue("query").jsonPrimitive.content)
    }

    @Test
    fun onlyItemsKeptBackCountAsPrivate() = runTest {
        val answer = """{"outcome":"ok","areas":[],"items":{"a":{"is_private":true,"show_from":null},"b":{"is_private":false}}}"""
        assertEquals(setOf("a"), valueOf(AtlasRepository(FakeDatabaseCalls(answer)).keptPrivate("x")))
    }

    @Test
    fun aRelationshipIsSentWithoutTheStepsItDoesNotHave() = runTest {
        val calls = FakeDatabaseCalls("""{"outcome":"ok","id":"r9"}""")
        AtlasRepository(calls).addRelationship(NewRelationship("c1", "c2", "mentors"))
        AtlasRepository(calls).addRelationship(NewRelationship("c1", "c2", "cousin_of", cousinDegree = 2, cousinRemoved = 1))
        assertEquals(false, "cousin_degree" in calls.sentArgs[0]!!)
        assertEquals("2", calls.sentArgs[1]!!.getValue("cousin_degree").jsonPrimitive.content)
    }

    @Test
    fun aNewItemGivesItsId() = runTest {
        assertEquals("e9", valueOf(AtlasRepository(FakeDatabaseCalls("""{"outcome":"ok","id":"e9"}""")).addEntry("s1", "The roof")))
    }

    @Test
    fun joiningSendsEveryChoiceInOneCall() = runTest {
        val calls = FakeDatabaseCalls("""{"outcome":"ok"}""")
        val pair = JoinPair(JoinKind.ENTRY, JoinSide("b1", "Lift", body = "Iron"), JoinSide("s1", "Lift"))
        val answers = SeriesChoices(
            listOf(PairAnswer.Merge(pair), PairAnswer.KeepBoth(pair, "Lift (book 2)"), PairAnswer.UseSeries(pair, "Notes")),
            listOf(OtherAnswer(JoinItem(JoinKind.IDEA, "i1", "Why?"), isMoving = false)),
        )
        SeriesRepository(calls, UnavailableTableReads).join("house", "stairwell", answers)
        val sent = calls.sentArgs.single()!!.getValue("choices").jsonObject
        val pairs = sent.getValue("same_name").jsonArray.map { it.jsonObject }
        assertEquals("book", pairs[0].getValue("picks").jsonObject.getValue("body").jsonPrimitive.content)
        assertEquals("Lift (book 2)", pairs[1].getValue("new_name").jsonPrimitive.content)
        assertEquals("Notes", pairs[2].getValue("idea_body").jsonPrimitive.content)
        assertEquals("keep", sent.getValue("items").jsonArray.single().jsonObject.getValue("choice").jsonPrimitive.content)
    }

    @Test
    fun readersCountChaptersFromTheFirstTheyCanOpen() = runTest {
        val answer = """{"outcome":"ok","story":{"id":"s1","slug":"x","title":"X"},"series":null,"areas":["bible"],"characters":[],
          "sections":[{"id":"w1","preset":"world","name":"","entries":[{"id":"e1","title":"Lift","tags":[],"body":"","show_from":null}]}],
          "chapters":[{"code":"a","title":"One"},{"code":"b","title":""}]}"""
        val shared = valueOf(StoryWorldRepository(FakeDatabaseCalls(answer)).shared("x"))
        assertEquals(2, shared.chapterNumber("b"))
        assertEquals(null, shared.chapterNumber(null))
        assertEquals("Lift", shared.entries.single().title)
    }
}
