/*
 * Tests what changing, deleting and bringing back a part of the Atlas sends (S1-E16-113).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

private const val DELETED = """{"outcome":"ok","relationship":{"id":"r1","note":"Only for the writer","is_private":true,"show_from":"ch4"}}"""

class AtlasChangeRepositoryTest {
    @Test
    fun aChangedRelationshipKeepsItsNoteAndBothLabels() = runTest {
        val calls = FakeDatabaseCalls("""{"outcome":"ok"}""")
        val changed = NewRelationship("c1", "c2", "custom", customLabel = "haunts", reverseLabel = "is haunted by", note = "Since 1985")
        assertTrue(AtlasChangeRepository(calls).changeRelationship("r1", changed) is DataResult.Success)
        val sent = calls.sentArgs.single()!!
        val words = listOf("relationship_id", "custom_label", "reverse_label", "note").map { sent.getValue(it).jsonPrimitive.content }
        assertEquals(listOf("r1", "haunts", "is haunted by", "Since 1985"), words)
    }

    @Test
    fun undoGivesBackTheWholeRowSoKeepPrivateHolds() = runTest {
        val removed = (AtlasChangeRepository(FakeDatabaseCalls(DELETED)).deleteRelationship("r1") as DataResult.Success).value
        val calls = FakeDatabaseCalls("""{"outcome":"ok"}""")
        AtlasChangeRepository(calls).restoreRelationship(removed)
        val row = calls.sentArgs.single()!!.getValue("removed").jsonObject
        assertEquals(DataJson.parseToJsonElement(DELETED).jsonObject.getValue("relationship"), row)
    }

    @Test
    fun anEventIsSentWithEveryField() = runTest {
        val calls = FakeDatabaseCalls("""{"outcome":"ok"}""")
        AtlasChangeRepository(calls).changeEvent(StoryEvent("v1", "The lift is built", "", 19611001.0, ""))
        val changes = calls.sentArgs.single()!!.getValue("changes").jsonObject
        assertEquals(setOf("title", "display_date", "sort_value", "description"), changes.keys)
        assertEquals(19611001.0, changes.getValue("sort_value").jsonPrimitive.content.toDouble())
    }

    @Test
    fun aSectionWithEntriesSaysSoInsteadOfGoing() = runTest {
        val answer = AtlasChangeRepository(FakeDatabaseCalls("""{"outcome":"not_empty"}""")).deleteSection("s1")
        assertEquals("not_empty", (answer as DataResult.Failure).hint)
    }

    @Test
    fun whereACharacterAppearsIsReadWithTheirPartInIt() = runTest {
        val answer = """{"outcome":"ok","chapters":[{"code":"ch1","position":1,"title":"Block C","is_pov":true,"is_present":false}]}"""
        val chapters = (AtlasRepository(FakeDatabaseCalls(answer)).appearancesOf("stairwell", "c1") as DataResult.Success).value
        assertEquals(ChapterAppearance("ch1", 1, "Block C", isPointOfView = true, isPresent = false), chapters.single())
    }

    @Test
    fun aCategoryHasTheWritersColorOrItsUsualOne() {
        assertEquals("family", categoryOf("parent_of"))
        assertEquals("green", swatchOf("family", mapOf("family" to "green")))
        assertEquals("blue", swatchOf("family", mapOf("family" to "a color of next year")))
        assertEquals("violet", swatchOf(categoryOf("custom"), emptyMap()))
    }
}
