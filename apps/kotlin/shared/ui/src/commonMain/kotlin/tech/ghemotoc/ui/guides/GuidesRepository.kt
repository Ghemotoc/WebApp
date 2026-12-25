/*
 * Reads the live writing guides (S1-E16-27; the website's src/features/guides/api/).
 * Who calls it: GuidesViewModel.
 * What it calls next: published_guides() for the guides and website_content() for their areas, the
 * same functions as the website; they give only what is live, in English where a translation is
 * missing.
 */
package tech.ghemotoc.ui.guides

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationException
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.Json
import tech.ghemotoc.core.database.PublishedGuidesRpc
import tech.ghemotoc.core.database.WebsiteContentRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map

/** The kind of content the areas are kept as. */
private const val AREA_KIND = "guide_area"

/** New fields a later version of the website adds are skipped. */
private val lenient = Json { ignoreUnknownKeys = true }

/** The guides. */
class GuidesRepository(private val calls: DatabaseCalls) {
    /**
     * The guides, area by area.
     *
     * @param language the app's language, such as "ro".
     */
    suspend fun areas(language: String): DataResult<List<GuideArea>> = coroutineScope {
        val areas = async { areaRows(language) }
        when (val guides = guideRows(language)) {
            is DataResult.Failure -> guides
            is DataResult.Success -> areas.await().map { rows ->
                guideAreas(areasFrom(rows), guidesFrom(guides.value))
            }
        }
    }

    private suspend fun guideRows(language: String): DataResult<List<GuideRow>> = calls.call(
        PublishedGuidesRpc.NAME,
        PublishedGuidesRpc.Args(wantedLanguage = language),
        PublishedGuidesRpc.Args.serializer(),
        ListSerializer(GuideRow.serializer()),
    )

    private suspend fun areaRows(language: String): DataResult<List<GuideRow>> = calls.call(
        WebsiteContentRpc.NAME,
        WebsiteContentRpc.Args(wantedKind = AREA_KIND, wantedLanguage = language),
        WebsiteContentRpc.Args.serializer(),
        ListSerializer(GuideRow.serializer()),
    )
}

/** The guides of [rows]; one written for a later version of the app is left out, and the rest stay. */
private fun guidesFrom(rows: List<GuideRow>): List<Guide> = rows.mapNotNull { row ->
    contentOf(row, GuideContent.serializer())?.let { Guide(row.key, row.languageCode, it) }
}

/** The areas of [rows] by their address. */
private fun areasFrom(rows: List<GuideRow>): Map<String, GuideAreaContent> =
    rows.mapNotNull { row -> contentOf(row, GuideAreaContent.serializer())?.let { row.key to it } }.toMap()

/** The content of [row], or null when it doesn't have the shape this app knows. */
private fun <T> contentOf(row: GuideRow, shape: KSerializer<T>): T? = try {
    lenient.decodeFromJsonElement(shape, row.content)
} catch (_: SerializationException) {
    null
}
