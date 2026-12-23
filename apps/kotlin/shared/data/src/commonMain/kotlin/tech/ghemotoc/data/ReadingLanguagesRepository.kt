/*
 * The story languages a member reads (APPS-3c; MARKETS-2c on the website).
 * Who calls it: Home, story lists and Settings, through GhemotocBackend.readingLanguages.
 * What it calls next: my_reading_languages() and set_my_reading_languages().
 */
package tech.ghemotoc.data

import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.MyReadingLanguagesRpc
import tech.ghemotoc.core.database.SetMyReadingLanguagesRpc

/** Reads and saves the languages. An empty list means none picked: use the app's own default. */
class ReadingLanguagesRepository(private val calls: DatabaseCalls) {
    /** The language codes in the order picked. Needs a signed-in member. */
    suspend fun mine(): DataResult<List<String>> =
        calls.call(MyReadingLanguagesRpc.NAME, null, MyReadingLanguagesRpc.result.nullable).emptyWhenNone()

    /** Saves [languages] (ten at most) and answers with what was kept; an empty list clears the pick. */
    suspend fun save(languages: List<String>): DataResult<List<String>> =
        calls.call(
            SetMyReadingLanguagesRpc.NAME,
            SetMyReadingLanguagesRpc.Args(languages),
            SetMyReadingLanguagesRpc.Args.serializer(),
            SetMyReadingLanguagesRpc.result.nullable,
        ).emptyWhenNone()
}

/** Both functions answer null for "none picked"; the screens get an empty list. */
private fun DataResult<List<String>?>.emptyWhenNone(): DataResult<List<String>> =
    map { languages -> languages ?: emptyList() }
