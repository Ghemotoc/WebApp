/*
 * The language a story opens in (S1-E16-119; the website's useOpeningEdition.ts and rememberedEdition.ts,
 * TRANSLATE-1b): the one this reader chose for the story before, else the app's own, else one they read.
 * Who calls it: StoryPageLoader, and ReaderViewModel when another language is picked.
 * What it calls next: the remembered_places table (own rows only, by row-level security),
 * remember_place() and story_opening_edition(). A visitor's choices stay on this phone.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.flow.first
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.MapSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.api.StoryEditionAnswer
import tech.ghemotoc.core.database.RememberPlaceRpc
import tech.ghemotoc.core.database.RememberedPlaceKind
import tech.ghemotoc.core.database.StoryOpeningEditionRpc

/** Where the choices are kept on this phone. */
private const val DEVICE_KEY = "reading.story_languages"

/** The most stories kept on the phone; the oldest choice goes first, as on the website. */
private const val MOST_KEPT = 200

/** A row of remembered_places, with what this file reads of it. */
@Serializable
private data class PlaceRow(val kind: RememberedPlaceKind, val place: LanguagePlace)

/** What the website keeps too. The other kinds of place have no language. */
@Serializable
private data class LanguagePlace(val languageCode: String? = null)

/** What story_opening_edition() answers. */
@Serializable
private data class OpeningEdition(val slug: String, @SerialName("language_code") val languageCode: String)

/** Reads and keeps the language of each story. */
class OpeningLanguageRepository internal constructor(
    private val calls: DatabaseCalls,
    private val tables: TableReads,
    private val device: DeviceStore,
    private val session: SessionRepository,
) {
    private val choices = MapSerializer(String.serializer(), String.serializer())

    /**
     * The edition this reader should see.
     *
     * @param storySlug the edition that was asked for.
     * @param editions every language of the story; the first one names the story.
     * @param appLanguage the language of the app's own texts.
     * @return its address, or null to stay: there is one language, or nothing could be read.
     */
    suspend fun editionFor(storySlug: String, editions: List<StoryEditionAnswer>, appLanguage: String): String? {
        if (editions.size < 2) return null
        // Step 1: the choice made before; the account's wins, because it is the same on every device.
        val firstSlug = editions.first().slug
        val chosen = accountChoice(firstSlug) ?: phoneChoices()[firstSlug]
        editions.firstOrNull { it.languageCode == chosen }?.let { return it.slug }
        // Step 2: the language the app is in.
        editions.firstOrNull { it.languageCode == appLanguage }?.let { return it.slug }
        // Step 3: a language they read, which the database knows, else the first edition.
        val answer = calls.call(
            StoryOpeningEditionRpc.NAME,
            StoryOpeningEditionRpc.Args(storySlug),
            StoryOpeningEditionRpc.Args.serializer(),
            OpeningEdition.serializer().nullable,
        )
        return (answer as? DataResult.Success)?.value?.slug
    }

    /**
     * Keeps the language picked for a story: on the phone at once, and on a member's account. One that
     * doesn't arrive is kept on this phone only; that is no reason to trouble the reader.
     */
    suspend fun choose(editions: List<StoryEditionAnswer>, languageCode: String) {
        val firstSlug = editions.firstOrNull()?.slug ?: return
        // The newest goes last, so the oldest are the ones dropped.
        val kept = (phoneChoices() - firstSlug + (firstSlug to languageCode)).entries.toList().takeLast(MOST_KEPT)
        device.write(DEVICE_KEY, DataJson.encodeToString(choices, kept.associate { it.key to it.value }))
        if (!isMember()) return
        calls.call(
            RememberPlaceRpc.NAME,
            RememberPlaceRpc.Args(
                placeKey = firstSlug,
                placeKind = RememberedPlaceKind.STORY_EDITION,
                placeValue = JsonObject(mapOf("languageCode" to JsonPrimitive(languageCode))),
            ),
            RememberPlaceRpc.Args.serializer(),
            RememberPlaceRpc.result,
        )
    }

    private suspend fun isMember(): Boolean = session.signInState.first { it != SignInState.Checking } == SignInState.SignedIn

    /** The language on the member's account, or null: a visitor, no choice yet, or no answer. */
    private suspend fun accountChoice(firstSlug: String): String? {
        if (!isMember()) return null
        val rows = tables.rowsWhere("remembered_places", "kind, place", "item_key", firstSlug, PlaceRow.serializer())
        return (rows as? DataResult.Success)?.value?.firstOrNull { it.kind == RememberedPlaceKind.STORY_EDITION }?.place?.languageCode
    }

    private fun phoneChoices(): Map<String, String> =
        device.read(DEVICE_KEY)?.let { text -> readOrNull { DataJson.decodeFromString(choices, text) } }.orEmpty()
}
