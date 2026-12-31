/*
 * Tests what the writer's own details, a character's picture and marketing notes send (S1-E16-41).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

private const val CAST = """{"outcome":"ok","story":{"id":"st1","slug":"lift","title":"Under the Lift"},
  "characters":[{"id":"c1","name":"Ana","sheet":{"voice":"Low."},"custom_values":{"d1":"214"},
    "picture":{"state":"visible","bucket":"atlas-images","path":"st1/a.jpg"},"picture_alt":"A woman with a lamp."}],
  "fields":[{"id":"d1","name":"Locker","is_hidden":false,"sheet_group":"basics","own_group":null},
    {"id":"d2","name":"Element","is_hidden":true,"sheet_group":null,"own_group":"Magic"},
    {"id":"d3","name":"Song","is_hidden":false,"sheet_group":null,"own_group":null}]}"""

private const val NOTES = """{"outcome":"ok","notes":{"back_cover_blurb":"A lift that listens."},
  "own_details":[{"id":"m1","name":"Newsletter","text":"In May."}]}"""

/** Registers a picture as "pic1" and says "ok" to the rest. */
private class PictureAccount : DatabaseCalls {
    val asked = mutableListOf<Pair<String, JsonObject>>()

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        asked += name to requireNotNull(args)
        val answer = if (name == "register_atlas_picture") "\"pic1\"" else """{"outcome":"ok"}"""
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }
}

class CharacterDetailsTest {
    private val account = PictureAccount()
    private val sentFiles = mutableListOf<String>()
    private val files = FileUploads { bucket, path, _ ->
        sentFiles += "$bucket/$path"
        DataResult.Success(Unit)
    }
    private val uploads = PictureUploadRepository(files, account, PreparedWebsite(isSuccess = false, body = ""))
    private val details = CharacterDetailsRepository(account, uploads)

    private fun sent(name: String) = account.asked.last { it.first == name }.second

    @Test
    fun aSheetIsReadWithItsOwnDetailsAndPicture() = runTest {
        val cast = (AtlasRepository(FakeDatabaseCalls(CAST)).cast("lift") as DataResult.Success).value
        val places = listOf(DetailPlace.Sheet("basics"), DetailPlace.Own("Magic"), DetailPlace.NoGroup)
        assertEquals(places, cast.details.map { it.place })
        assertTrue(cast.details[1].isHidden)
        val ana = cast.characters.single()
        assertEquals("214", ana.ownValues["d1"])
        assertEquals("st1/a.jpg", ana.picture?.path)
        assertEquals("A woman with a lamp.", ana.pictureAlt)
    }

    @Test
    fun aDetailStandsInOnePlaceAndTheOtherIsSentAsNull() = runTest {
        details.add("lift", "Element", DetailPlace.Own("Magic"))
        assertEquals(JsonNull, sent("add_character_detail").getValue("sheet_group"))
        assertEquals("Magic", sent("add_character_detail").getValue("own_group").jsonPrimitive.content)
        details.add("lift", "Locker", DetailPlace.Sheet("basics"))
        assertEquals("basics", sent("add_character_detail").getValue("sheet_group").jsonPrimitive.content)
        assertEquals(JsonNull, sent("add_character_detail").getValue("own_group"))
    }

    @Test
    fun aPictureGoesUnderItsStoryAndThenOnTheSheet() = runTest {
        details.setPicture("st1", "c1", ReadyPicture(ByteArray(3), "ana.jpg"))
        assertEquals(listOf("register_atlas_picture", "set_character_picture"), account.asked.map { it.first })
        assertTrue(sentFiles.single().startsWith("atlas-images/st1/"))
        assertEquals("pic1", sent("set_character_picture").getValue("new_picture_id").jsonPrimitive.content)
    }

    @Test
    fun linesOfASheetGoOutWithTheOwnDetailsInOneSave() = runTest {
        details.fillIn("c1", mapOf("voice" to "Low."), mapOf("d1" to "215"))
        val changes = sent("update_story_character").getValue("changes").jsonObject
        assertEquals("Low.", changes.getValue("sheet").jsonObject.getValue("voice").jsonPrimitive.content)
        assertEquals("215", changes.getValue("custom").jsonObject.getValue("d1").jsonPrimitive.content)
        assertEquals(1, account.asked.size)
    }

    @Test
    fun marketingNotesAreReadAndEachSavesByItself() = runTest {
        val notes = (MarketingRepository(FakeDatabaseCalls(NOTES)).notes("lift") as DataResult.Success).value
        assertEquals("A lift that listens.", notes.notes["back_cover_blurb"])
        assertEquals(MarketingDetail("m1", "Newsletter", "In May."), notes.ownDetails.single())
        MarketingRepository(account).write("lift", "launch_notes", "In June.")
        assertEquals(setOf("launch_notes"), sent("update_story_marketing").getValue("changes").jsonObject.keys)
    }
}
