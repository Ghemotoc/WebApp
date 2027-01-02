/*
 * "What readers see": which parts of a story's Atlas readers get, and from which chapter
 * (S1-E16-104, S1-E16-106; src/features/atlas/api/readerView.ts on the website, S1-E17-32 and S1-E17-35).
 * Who calls it: the Atlas screens, through GhemotocBackend.readerView, and AtlasRepository.
 * What it calls next: the functions behind the website's page. Only the writer gets an answer, and
 * the database alone decides what a reader sees.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.PreviewStoryPlanRpc
import tech.ghemotoc.core.database.SetCharacterPublicPartsRpc
import tech.ghemotoc.core.database.SetPlanItemPrivacyRpc
import tech.ghemotoc.core.database.SetPlanItemShowFromRpc
import tech.ghemotoc.core.database.SetStoryPublicAreasRpc
import tech.ghemotoc.core.database.StoryPlanVisibilityRpc

/** One item's own choices. @property showFrom the code of the chapter readers must reach first, or null for the start. */
@Serializable
data class ItemVisibility(
    @SerialName("is_private") val isPrivate: Boolean = false,
    @SerialName("show_from") val showFrom: String? = null,
)

/** A chapter an item can wait for. */
@Serializable
data class WaitingChapter(val code: String, val position: Int, val title: String = "")

/**
 * Every choice of one story.
 *
 * @property areas the parts readers get, named as in SharedPart.
 * @property items by the ID of a character, relationship, section, entry or event.
 * @property sheetParts by a character's ID: the open groups of the sheet and the IDs of the open
 *   details of the writer's own.
 */
@Serializable
data class PlanVisibility(
    val areas: List<String> = emptyList(),
    val items: Map<String, ItemVisibility> = emptyMap(),
    @SerialName("sheet_parts") val sheetParts: Map<String, List<String>> = emptyMap(),
    val chapters: List<WaitingChapter> = emptyList(),
) {
    /** The choices for [itemId]; one that was never touched shows from the start. */
    fun of(itemId: String): ItemVisibility = items[itemId] ?: ItemVisibility()

    /** The chapter [itemId] waits for, or null for the start; a chapter that is gone counts as the start. */
    fun chapterOf(itemId: String): WaitingChapter? = of(itemId).showFrom?.let { code -> chapters.firstOrNull { it.code == code } }

    /** What readers see of the sheet of [characterId]. */
    fun partsOf(characterId: String): List<String> = sheetParts[characterId].orEmpty()
}

/** This list with [part] in it or not. */
fun List<String>.with(part: String, isOn: Boolean): List<String> = if (isOn) (this + part).distinct() else this - part

/** Reads and changes what readers see of the member's own Atlas. */
class ReaderViewRepository(private val calls: DatabaseCalls) {
    /** Every choice of the story. */
    suspend fun visibility(storySlug: String): DataResult<PlanVisibility> =
        calls.ask(
            StoryPlanVisibilityRpc.NAME,
            StoryPlanVisibilityRpc.Args(storySlug),
            StoryPlanVisibilityRpc.Args.serializer(),
            PlanVisibility.serializer(),
        )

    /** "Preview as a reader": everything shared, and on each waiting item the chapter it waits for. */
    suspend fun preview(storySlug: String): DataResult<SharedWorld> =
        calls.ask(
            PreviewStoryPlanRpc.NAME,
            PreviewStoryPlanRpc.Args(storySlug),
            PreviewStoryPlanRpc.Args.serializer(),
            SharedWorld.serializer(),
        )

    /** Shares exactly these [areas]. */
    suspend fun setAreas(storySlug: String, areas: List<String>): DataResult<Unit> =
        calls.change(
            SetStoryPublicAreasRpc.NAME,
            SetStoryPublicAreasRpc.Args(areas = areas, storySlug = storySlug),
            SetStoryPublicAreasRpc.Args.serializer(),
        )

    /** Keeps an item back from readers, or lets them see it: a character, relationship, section, entry or event. */
    suspend fun setKeptPrivate(itemId: String, isPrivate: Boolean): DataResult<Unit> =
        calls.change(SetPlanItemPrivacyRpc.NAME, SetPlanItemPrivacyRpc.Args(itemId, isPrivate), SetPlanItemPrivacyRpc.Args.serializer())

    /**
     * Shows an item once a reader gets to a chapter.
     *
     * @param chapterCode the chapter, or "" for the start.
     * @param storySlug the book the writer is in: an item of a series waits for a chapter in each book.
     */
    suspend fun setShowFrom(itemId: String, chapterCode: String, storySlug: String): DataResult<Unit> =
        calls.change(
            SetPlanItemShowFromRpc.NAME,
            SetPlanItemShowFromRpc.Args(chapterCode = chapterCode, inStorySlug = storySlug, itemId = itemId),
            SetPlanItemShowFromRpc.Args.serializer(),
        )

    /** Opens exactly these [parts] of a character's sheet. */
    suspend fun setSheetParts(characterId: String, parts: List<String>): DataResult<Unit> =
        calls.change(
            SetCharacterPublicPartsRpc.NAME,
            SetCharacterPublicPartsRpc.Args(characterId = characterId, parts = parts),
            SetCharacterPublicPartsRpc.Args.serializer(),
        )
}
