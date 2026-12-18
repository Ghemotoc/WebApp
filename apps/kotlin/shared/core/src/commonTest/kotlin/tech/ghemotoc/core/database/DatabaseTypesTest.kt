/*
 * Tests for the generated database types (APPS-2a): they read what Supabase sends and write
 * what a database function expects, with the column names the database uses. They run on the
 * JVM, the iPhone simulator and Android from the same file.
 */
package tech.ghemotoc.core.database

import kotlinx.serialization.json.Json
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class DatabaseTypesTest {
    /** The settings the apps decode with: columns a newer database adds don't break older apps. */
    private val json = Json { ignoreUnknownKeys = true }

    @Test
    fun aReportIsSentWithTheDatabaseNamesAndLeavesOutOptionalArgumentsThatAreNotGiven() {
        val args = ReportItemRpc.Args(
            itemReference = "inkwolf",
            itemType = ReportableType.PROFILE,
            reason = ReportReason.HARASSMENT,
        )
        val sent = json.encodeToString(ReportItemRpc.Args.serializer(), args)

        assertTrue(sent.contains("\"item_reference\":\"inkwolf\""))
        assertTrue(sent.contains("\"item_type\":\"profile\""))
        assertTrue(sent.contains("\"reason\":\"harassment\""))
        // Left out, so Postgres uses its own default.
        assertFalse(sent.contains("details"))
    }

    @Test
    fun theReportReceiptIsReadEvenWhenTheDatabaseSendsAColumnTheAppDoesNotKnow() {
        val received = """[{"received_at":"2026-12-18T08:00:00Z","report_reference":"R-1","later":1}]"""

        val rows = json.decodeFromString(ReportItemRpc.result, received)

        assertEquals(listOf(ReportItemRpc.Row("2026-12-18T08:00:00Z", "R-1")), rows)
    }

    @Test
    fun aWholeNumberFromTheDatabaseReadsIntoTheNumberType() {
        assertEquals(3.0, json.decodeFromString(MyUnreadNotificationCountRpc.result, "3"))
    }
}
