/*
 * The interface texts the team changed after this version of the app was made (S1-E16-115; the
 * website's interface-text-overrides.ts, story S1-E11-18).
 * Who calls it: FollowTeamTexts in shared/ui, at the start and each time the app is opened again.
 * What it calls next: published_interface_text(), and DeviceStore for the texts of the next start.
 *
 * The database answers with every changed text of a language, staff pages included. shared/ui takes
 * out what this app has no text for, and only the rest is kept.
 */
package tech.ghemotoc.data

import kotlin.time.Duration.Companion.minutes
import kotlin.time.TimeMark
import kotlin.time.TimeSource
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.PublishedInterfaceTextRpc

/** How long an answer is right while the app stays open. */
private val STAYS_RIGHT = 5.minutes

/** The texts as the phone keeps them. @property version the version they were numbered for. */
@Serializable
private data class KeptTexts(val version: String, val texts: Map<String, String>)

/** Reads the changed texts, and keeps the ones the app has on this phone. */
class TeamTexts internal constructor(
    private val calls: DatabaseCalls,
    private val device: DeviceStore,
    private val clock: TimeSource = TimeSource.Monotonic,
) {
    private var readAt: TimeMark? = null
    private var readIn: String? = null
    private val reading = Mutex()

    /**
     * Reads the live changed texts of [language] and keeps them for the next start.
     *
     * @param version the version of the app's texts that [sorted] numbers them for.
     * @param sorted takes the texts by the website's key, "common:nav.help", and gives the ones this app has.
     * @return what [sorted] gave, or null when the last answer is younger than five minutes or none came:
     *   what shows stays.
     */
    suspend fun refresh(
        language: String,
        version: String,
        sorted: suspend (Map<String, String>) -> Map<String, String>,
    ): Map<String, String>? = reading.withLock {
        val isRight = readIn == language && readAt?.let { it.elapsedNow() < STAYS_RIGHT } == true
        if (isRight) return null
        val args = PublishedInterfaceTextRpc.Args(wantedLocale = language)
        val answer = calls.call(
            PublishedInterfaceTextRpc.NAME,
            args,
            PublishedInterfaceTextRpc.Args.serializer(),
            PublishedInterfaceTextRpc.result,
        )
        if (answer !is DataResult.Success) return null
        val changed = answer.value.mapNotNull { row -> row.textKey?.let { key -> row.text?.let { text -> key to text } } }.toMap()
        val texts = sorted(changed)
        keep(language, version, texts)
        // Only now: a page that closes while the texts are sorted leaves the question open for the next one.
        readAt = clock.markNow()
        readIn = language
        texts
    }

    /** The texts kept for [language]; none when they were kept for another [version] of the app's texts. */
    fun kept(language: String, version: String): Map<String, String> {
        val stored = device.read(placeOf(language)) ?: return emptyMap()
        val kept = runCatching { DataJson.decodeFromString(KeptTexts.serializer(), stored) }.getOrNull()
        return kept?.takeIf { it.version == version }?.texts.orEmpty()
    }

    private fun keep(language: String, version: String, texts: Map<String, String>) {
        if (texts.isEmpty()) return device.remove(placeOf(language))
        device.write(placeOf(language), DataJson.encodeToString(KeptTexts.serializer(), KeptTexts(version, texts)))
    }

    private fun placeOf(language: String) = "team-texts-$language"
}
