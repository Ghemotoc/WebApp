/*
 * An account with a story in two languages and a chapter with earlier versions (S1-E16-40). It keeps
 * what is sent to it, so LanguagesWalk can see what a tap did.
 * Who calls it: LanguagesWalk.kt.
 * What it calls next: nothing; it answers like the database functions of the same name.
 */
package tech.ghemotoc.android.pictures

import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.TableReads

/** The original chapter, with bold words. */
internal const val ORIGINAL_CHAPTER =
    "The tide **turned** at nine.\n\nNobody on the pier spoke, because the light had gone out and the last boat was still at sea.\n\nAna counted to a hundred."

/** What the earlier version of the original chapter says. */
internal const val EARLIER_TEXT = "The tide turned at eight.\n\nEverybody on the pier spoke at once."

private fun quoted(words: String) = DataJson.encodeToString(String.serializer(), words)

/** The account. */
internal class LanguagesAccount : DatabaseCalls, TableReads {
    /** True while no change reaches the account. */
    @Volatile var isOffline = false

    /** The languages beside English, each with its title. */
    val translations: MutableMap<String, String> = java.util.concurrent.ConcurrentSkipListMap(mapOf("ro" to "Luminile portului"))

    /** The text of each chapter. */
    val texts: MutableMap<String, String> = java.util.concurrent.ConcurrentHashMap(mapOf("ch1" to ORIGINAL_CHAPTER, "ro1" to ORIGINAL_CHAPTER))

    /** True once somebody started the second chapter in Romanian. */
    @Volatile private var hasSecond = false

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val answer = read(name, args) ?: if (isOffline) return DataResult.Failure(DataProblem.Offline) else change(name, args)
        // The frame around the page asks for more, such as the count on Inbox.
        return if (answer == null) DataResult.Failure(DataProblem.ServerError) else DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    /** What the pages ask, which changes nothing. */
    private fun read(name: String, args: JsonObject?): String? = when (name) {
        "age_band" -> "\"18_plus\""
        "world_language_codes" -> """["en","ro","sv","de","fr","ja"]"""
        "story_languages" -> editions()
        "story_translation_chapters" -> chapters()
        "chapter_translation_source" -> source()
        "my_chapter_versions" -> versions(args?.values?.first()?.jsonPrimitive?.content)
        else -> null
    }

    /** What a function changes, and its answer. */
    private fun change(name: String, args: JsonObject?): String? {
        fun sent(key: String) = args?.get(key)?.jsonPrimitive?.content.orEmpty()
        return when (name) {
            "add_story_language" -> {
                val code = args.orEmpty().entries.first { "language" in it.key }.value.jsonPrimitive.content
                translations[code] = args.orEmpty().entries.first { "title" in it.key }.value.jsonPrimitive.content
                """{"outcome":"ok","slug":"harbor-$code"}"""
            }
            "delete_my_story" -> {
                translations.remove(args.orEmpty().values.first().jsonPrimitive.content.removePrefix("harbor-"))
                """{"outcome":"ok"}"""
            }
            "start_chapter_translation" -> {
                hasSecond = true
                texts["ro2"] = ""
                """{"outcome":"ok","code":"ro2"}"""
            }
            "save_chapter_draft" -> {
                texts[args.orEmpty().entries.first { "code" in it.key }.value.jsonPrimitive.content] = sent("body")
                """{"status":"saved","version":2}"""
            }
            "restore_chapter_version" -> {
                texts["ch1"] = EARLIER_TEXT
                """{"status":"saved","version":3,"body":${quoted(EARLIER_TEXT)}}"""
            }
            else -> null
        }
    }

    private fun editions(): String {
        val others = translations.map { (code, title) ->
            """{"slug":"harbor-$code","language_code":"$code","title":"$title","blurb":"Un oraș care nu doarme.",
                "is_first_edition":false,"chapters_in_story":3,"chapters_published":${if (code == "ro") 1 else 0},"is_public":${code == "ro"}}"""
        }
        val original = """{"slug":"harbor","language_code":"en","title":"Harbor lights","blurb":"A town that never sleeps.",
            "is_first_edition":true,"chapters_in_story":3,"chapters_published":2,"is_public":true}"""
        return """{"languages_max":10,"editions":[${(listOf(original) + others).joinToString()}]}"""
    }

    private fun chapters(): String {
        val second = if (hasSecond) """"code":"ro2","title":null,"status":"draft"""" else """"code":null,"title":null,"status":null"""
        return """[
          {"number":1,"kind":"chapter","original_code":"ch1","original_title":"The lamp","original_status":"published","code":"ro1","title":"Lampa","status":"published"},
          {"number":2,"kind":"chapter","original_code":"ch2","original_title":"Low water","original_status":"published",$second},
          {"number":3,"kind":"chapter","original_code":"ch3","original_title":null,"original_status":"draft","code":null,"title":null,"status":null}]"""
    }

    private fun source() = """{"language_code":"ro","original":{"language_code":"en","story_slug":"harbor","title":"The lamp",
        "body":${quoted(ORIGINAL_CHAPTER)},"is_published":true}}"""

    /** Only the original's first chapter has earlier versions. */
    private fun versions(code: String?): String = if (code != "ch1") {
        """{"outcome":"ok","versions":[]}"""
    } else {
        """{"outcome":"ok","versions":[
          {"id":"v3","created_at":"2026-12-28T09:10:00Z","reason":"autosave","word_count":31},
          {"id":"v2","created_at":"2026-12-27T18:40:00Z","reason":"published","word_count":30},
          {"id":"v1","created_at":"2026-12-02T07:05:00Z","reason":"edited","word_count":12}]}"""
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> = when (table) {
        // Without a username writing would be off.
        "profiles" -> decoded(row, """{"handle":"ana","pen_name":"Ana Marin"}""")
        else -> DataResult.Success(emptyList())
    }

    override suspend fun <R> rowsWhere(table: String, columns: String, column: String, value: String, row: KSerializer<R>): DataResult<List<R>> =
        when (table) {
            "chapters" -> decoded(row, chapterRow(value))
            "chapter_revisions" -> decoded(row, """{"title":"The lamp","body":${quoted(EARLIER_TEXT)}}""")
            else -> DataResult.Success(emptyList())
        }

    private fun chapterRow(code: String): String {
        val isOriginal = code.startsWith("ch")
        val story = if (isOriginal) """"slug":"harbor","title":"Harbor lights"""" else """"slug":"harbor-ro","title":"Luminile portului""""
        return """{"code":"$code","status":"draft","position":1,"draft_title":"${if (isOriginal) "The lamp" else "Lampa"}","draft_version":1,
            "draft_body":${quoted(texts[code].orEmpty())},"draft_saved_at":"2026-12-28T09:10:00Z",
            "stories":{$story,"chapters":[{"position":1},{"position":2}]}}"""
    }

    private fun <R> decoded(row: KSerializer<R>, json: String): DataResult<List<R>> =
        DataResult.Success(DataJson.decodeFromString(ListSerializer(row), "[$json]"))
}
