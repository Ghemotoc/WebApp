/*
 * An account with two stories, a plan, a library and one old data copy, for the walk through the
 * downloads (S1-E16-41). It keeps the ZIP it is sent, so the walk can look inside.
 * Who calls it: OwnFilesWalk.kt.
 * What it calls next: OwnStoryAccount and SampleDatabase for everything the downloads don't ask.
 */
package tech.ghemotoc.android.pictures

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.data.AccountFiles
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

private const val PICTURE = "11111111-1111-4111-8111-111111111111"
private const val HARBOR = "id-harbor"

private val plans = """
    "story_plans":[{"story_id":"$HARBOR","logline":"A town that never sleeps learns to.","series_name":"","word_target":60000,
        "writing_status":"drafting","publishing_route":"","linked_project_label":"","linked_project_url":""}],
    "story_plan_acts":[{"id":"act-1","story_id":"$HARBOR","position":1,"name":""}],
    "story_characters":[
        {"id":"ana","story_id":"$HARBOR","name":"Ana Marin","role":"protagonist","gender":null,"sheet":{"age_or_born":"17","appearance":"Red coat"},"custom_values":{},
            "first_appearance_chapter_id":"c1","is_private":false},
        {"id":"dan","story_id":"$HARBOR","name":"Dan","role":"minor","gender":null,"sheet":{},"custom_values":{},"first_appearance_chapter_id":null,"is_private":true}],
    "story_character_fields":[],
    "story_character_relationships":[{"id":"r1","story_id":"$HARBOR","from_character_id":"ana","to_character_id":"dan","kind":"cousin_of","custom_label":"",
        "reverse_label":"","cousin_degree":null,"cousin_removed":null,"note":"","is_private":false}],
    "story_bible_sections":[{"id":"s1","story_id":"$HARBOR","preset":"people_places","name":"","position":1,"is_private":false}],
    "story_bible_entries":[{"id":"e1","story_id":"$HARBOR","section_id":"s1","title":"The lighthouse","tags":["night"],"body":"Built in **1901**.","is_private":false}],
    "story_events":[{"id":"v1","story_id":"$HARBOR","title":"The light goes out","display_date":"1989","sort_value":1,"description":"","is_private":false}],
    "chapter_plans":[{"chapter_id":"c1","story_id":"$HARBOR","kind":"scene","planning_status":"done","pov_character_id":"ana","pov_is_narrator":false,
        "act_id":"act-1","word_target":null,"world_date":"","location":"Harbor","summary":"Ana finds the key."}],
    "chapter_plan_characters":[{"chapter_id":"c1","character_id":"ana","story_id":"$HARBOR"}],
    "chapter_scenes":[],
    "story_ideas":[{"id":"n1","story_id":"$HARBOR","kind":"question","body":"Who locks the door?","outcome":"","done_at":null,"created_at":"2026-12-01T10:00:00+00:00"}],
    "story_marketing":[{"story_id":"$HARBOR","back_cover_blurb":"","comparable_titles":"","hooks_keywords":"","query_pitch":"","launch_notes":""}]
"""

private fun story(id: String, slug: String, title: String) = """{"id":"$id","slug":"$slug","title":"$title","language_code":"en",
    "completion_status":"ongoing","created_at":"2026-10-17T10:00:00+00:00","first_published_at":null,"updated_at":"2026-12-20T10:00:00+00:00",
    "deleted_at":null,"play_cast":[]}"""

private fun chapter(id: String, position: Int, status: String, title: String, body: String) = """{"id":"$id","story_id":"$HARBOR","position":$position,
    "status":"$status","layout":"prose","poem_alignment":"left","draft_title":"$title","published_title":null,"draft_body":"$body",
    "created_at":"2026-10-17T10:00:00+00:00","first_published_at":null,"last_published_at":null,"deleted_at":null}"""

/** What my_data_export() answers. */
private val exportJson = """{"format":"data-export-2","user_id":"22222222-2222-4222-8222-222222222222","made_at":"2026-12-28T10:00:00+00:00",
    "account":{"email":"ana@example.com","profile":{"handle":"ana","pen_name":"Ana Marin"}},
    "library":[{"shelf":"saved","title":"Salt, and \"smoke\"","writer":"Mara","path":"/s/salt","added_at":"2026-12-01T10:00:00+00:00"},
        {"shelf":"reading","title":"Gone","writer":"Dan","path":null,"added_at":"2026-12-02T10:00:00+00:00"}],
    "tables":{"blocks":[],"stories":[${story(HARBOR, "harbor", "Harbor lights")},${story("id-empty", "empty", "Not started")}],
        "chapters":[${chapter("c1", 1, "published", "The key", "The **lamp** went out.\\n\\nȘtefan ran.")},
            ${chapter("c2", 2, "draft", "The storm", "Rain.\\n\\n![A red key](picture:$PICTURE)")}],
        "chapter_embeds":[],"picture_checks":[],$plans}}"""

private fun copyRow(id: String, created: String, expires: String) = """{"id":"$id","state":"ready","file_name":"u/$id.zip","file_size":4000,
    "story_count":2,"created_at":"$created","ready_at":"$created","expires_at":"$expires"}"""

/** @param rest answers what the downloads don't ask. */
internal class OwnFilesAccount(private val rest: DatabaseCalls, private val tables: TableReads) : DatabaseCalls, TableReads, AccountFiles {
    /** False holds the making of a file, so the window can be looked at while it works. */
    val mayAnswer = MutableStateFlow(true)

    /** What the next question of the downloads is refused with, or null. */
    @Volatile var problem: DataResult.Failure? = null

    /** The finished ZIP, once it was sent. */
    @Volatile var kept: ByteArray? = null

    private val copies = mutableListOf(copyRow("old", "2026-11-03T10:00:00+00:00", "2026-11-10T10:00:00+00:00"))

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val answer = when (name) {
            "my_data_export" -> exportJson
            "atlas_download" -> """{"outcome":"ok","series":null,"books":[{"id":"$HARBOR","slug":"harbor","title":"Harbor lights","language_code":"en",
                "tables":{"stories":[${story(HARBOR, "harbor", "Harbor lights")}],"chapters":[${chapter("c1", 1, "published", "The key", "")}],$plans},"pictures":{}}]}"""
            "request_data_export" -> """{"export_id":"new","file_name":"u/new.zip"}"""
            "finish_data_export" -> {
                copies.add(copyRow("new", "2026-12-28T10:00:00+00:00", "2099-01-04T10:00:00+00:00"))
                "{}"
            }
            else -> return rest.call(name, args, result)
        }
        mayAnswer.first { it }
        problem?.let { return it }
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> = tables.rows(table, columns, row)

    override suspend fun <R> rowsWhere(table: String, columns: String, column: String, value: String, row: KSerializer<R>): DataResult<List<R>> =
        if (table == "exports") {
            DataResult.Success(DataJson.decodeFromString(ListSerializer(row), copies.toString()))
        } else {
            tables.rowsWhere(table, columns, column, value, row)
        }

    override suspend fun read(bucket: String, path: String): DataResult<ByteArray> = DataResult.Failure(DataProblem.NotFound)

    override suspend fun sendCopy(name: String, bytes: ByteArray): DataResult<Unit> {
        kept = bytes
        return DataResult.Success(Unit)
    }

    override suspend fun deleteCopies(names: List<String>): DataResult<Unit> = DataResult.Success(Unit)

    override suspend fun copyAddress(name: String, savedName: String): DataResult<String> =
        DataResult.Success("https://files.example/$name?download=$savedName")
}
