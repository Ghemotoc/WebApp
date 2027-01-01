/*
 * What stands in data.json of a member's copy, and how long a copy can be opened (S1-E16-41).
 * Who calls it: the Android unit tests.
 */
package tech.ghemotoc.android.ownfiles

import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlin.time.Instant
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.DataCopy
import tech.ghemotoc.ui.ownfiles.dataFile
import tech.ghemotoc.ui.settings.isStillThere

class DataCopyFilesTest {
    private val whole = Json.parseToJsonElement(
        """{"format":"data-export-2","library":[{"title":"Salt","path":"/s/salt"},{"title":"Gone","path":null}],
            "a_group_from_later":{"kept":[1,null]}}""",
    ).jsonObject

    @Test
    fun `the data file keeps everything the database sent, groups this app doesn't know included`() {
        val written = Json.parseToJsonElement(dataFile(whole)).jsonObject
        assertEquals(whole - "library", written - "library")
        assertContains(dataFile(whole), "\n  \"format\": \"data-export-2\"")
    }

    @Test
    fun `each story of the library gets a link, or none when it can't be read any more`() {
        val library = Json.parseToJsonElement(dataFile(whole)).jsonObject.getValue("library").jsonArray.map { it.jsonObject }
        assertEquals(JsonPrimitive(GhemotocBrand.siteUrl + "/s/salt"), library.first()["link"])
        assertEquals(JsonNull, library.last()["link"])
    }

    @Test
    fun `a copy can be opened until its seven days are over`() {
        val copy = DataCopy("c", "ready", "u/c.zip", createdAt = "2026-12-28T10:00:00+00:00", expiresAt = "2027-01-04T10:00:00+00:00")
        assertTrue(copy.isStillThere(Instant.parse("2027-01-04T09:59:00Z")))
        assertFalse(copy.isStillThere(Instant.parse("2027-01-04T10:00:00Z")))
        assertFalse(copy.copy(expiresAt = null).isStillThere(Instant.parse("2027-01-01T10:00:00Z")))
    }
}
