/*
 * Reads and saves the member's reading settings on the account (APPS-RS-1; story S1-E4-02).
 * Who calls it: ReadingSettingsKeeper; screens use the keeper, never this directly.
 * What it calls next: the reading_settings table (the member's own row only, by row-level
 * security) and save_reading_settings().
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.SaveReadingSettingsRpc

private const val SETTINGS_TABLE = "reading_settings"
private const val SETTINGS_COLUMNS =
    "font, text_size, line_spacing, line_width, paper, night_by_clock, night_from, night_until, " +
        "reading_ruler, time_left, side_panel"

/** The settings kept on the account. */
internal class ReadingSettingsRepository(private val calls: DatabaseCalls, private val tables: TableReads) {
    /** The member's settings; the defaults when none were saved yet. */
    suspend fun mine(): DataResult<ReadingSettings> =
        tables.rows(SETTINGS_TABLE, SETTINGS_COLUMNS, StoredReadingSettings.serializer())
            .map { rows -> rows.firstOrNull()?.toSettings() ?: ReadingSettings() }

    /**
     * Saves the whole set. The arguments are written by hand because an empty text size or time
     * must be sent as null ("follow the device", "not set"); the typed call leaves nulls out, and
     * the function has no default for them.
     */
    suspend fun save(settings: ReadingSettings): DataResult<Unit> {
        val stored = settings.toStored()
        val args = JsonObject(
            mapOf(
                "wanted_font" to JsonPrimitive(stored.font),
                "wanted_text_size" to (stored.textSize?.let { JsonPrimitive(it) } ?: JsonNull),
                "wanted_line_spacing" to JsonPrimitive(stored.lineSpacing),
                "wanted_line_width" to JsonPrimitive(stored.lineWidth),
                "wanted_paper" to JsonPrimitive(stored.paper),
                "wanted_night_by_clock" to JsonPrimitive(stored.nightByClock),
                "wanted_night_from" to JsonPrimitive(stored.nightFrom),
                "wanted_night_until" to JsonPrimitive(stored.nightUntil),
                "wanted_reading_ruler" to JsonPrimitive(stored.readingRuler),
                "wanted_time_left" to JsonPrimitive(stored.timeLeft),
                "wanted_side_panel" to JsonPrimitive(stored.sidePanel),
            ),
        )
        return calls.call(SaveReadingSettingsRpc.NAME, args, SaveReadingSettingsRpc.result)
    }
}
