/*
 * Which cover a story gets (APPS-HUB-1; Kotlin port of the website's
 * src/components/covers/automaticCover.ts and src/lib/coverWriterName.ts).
 * Who calls it: every screen that draws a cover (Home's Continue reading card and shelves).
 * What it calls next: CoverDesigns.kt.
 *
 * The rules (S1-E3-13): a story without a cover of its own gets one of seven patterns picked by
 * its ID, so it is the same on the website and in the apps and never changes. In a row, two
 * neighbours never share a pattern; a cover the writer chose is never changed.
 * CoverChoiceTest runs cases worked out with the website's own code.
 */
package tech.ghemotoc.ui.covers

import tech.ghemotoc.core.rules.CoverTitleFont
import tech.ghemotoc.core.rules.CoverTitleLook

/** The style of an uploaded cover that has the paper label over it (CALM-4). */
private const val PICTURE_STYLE = "picture"

/**
 * What the database says about a story's cover.
 *
 * @property storyId picks the automatic cover; never shown.
 * @property isDrawn true when the writer drew the cover in the cover maker.
 * @property uploadedFor the story's slug when the writer uploaded the cover, else null.
 */
data class CoverSource(
    val storyId: String,
    val isDrawn: Boolean = false,
    val design: String? = null,
    val background: String? = null,
    val accent: String? = null,
    val style: String? = null,
    val titleFont: String? = null,
    val uploadedFor: String? = null,
)

/**
 * A cover ready to draw.
 *
 * @property pattern the pattern behind the label, or null for a plain colour.
 * @property upload the writer's own picture. The rest is then the automatic cover, for when the
 *   picture can't be shown.
 */
data class CoverChoice(
    val pattern: CoverPattern?,
    val background: CoverColour,
    val accent: CoverColour,
    val look: CoverTitleLook = CoverTitleLook.LABEL,
    val font: CoverTitleFont = CoverTitleFont.READING,
    val upload: CoverUpload? = null,
) {
    /** False for a picture alone; the title then stands under the cover as text. */
    val drawsTitle: Boolean get() = upload == null || upload.hasLabel
}

/** The hash's starting value and multiplier (FNV-1a, 32 bits), the website's hashText(). */
private const val HASH_START = 0x811C9DC5u
private const val HASH_MULTIPLIER = 0x01000193u

/** How many choices a row looks through; the second always differs from the first. */
private const val CHOICES_IN_A_ROW = 3

/** A small stable hash of [text]; another [seed] gives another sequence. */
private fun hashText(text: String, seed: Int): UInt {
    var hash = HASH_START xor seed.toUInt()
    // UInt multiplication drops what doesn't fit 32 bits, as Math.imul does on the website.
    for (character in text) hash = (hash xor character.code.toUInt()) * HASH_MULTIPLIER
    return hash
}

/**
 * The patterns a story may take, best first, no two in a row the same.
 *
 * @param storyId the story's ID.
 * @param count how many to list.
 */
fun automaticPatterns(storyId: String, count: Int = CHOICES_IN_A_ROW): List<CoverPattern> {
    val choices = mutableListOf<CoverPattern>()
    var seed = 0
    while (choices.size < count) {
        val index = (hashText(storyId, seed) % CoverPattern.automatic.size.toUInt()).toInt()
        val pattern = CoverPattern.automatic[index]
        if (pattern != choices.lastOrNull()) choices.add(pattern)
        seed += 1
    }
    return choices
}

/** A pattern in its own colours, under the paper label every automatic cover has. */
private fun automaticCover(pattern: CoverPattern, source: CoverSource): CoverChoice =
    CoverChoice(pattern, pattern.background, pattern.accent, CoverTitleLook.LABEL, fontOf(source), uploadOf(source))

/** The uploaded picture; an upload without a style is the picture alone, as on the website. */
private fun uploadOf(source: CoverSource): CoverUpload? =
    source.uploadedFor?.let { slug -> CoverUpload(slug, hasLabel = source.style == PICTURE_STYLE) }

/** The title font the writer picked; Literata when there is none. */
private fun fontOf(source: CoverSource): CoverTitleFont =
    CoverTitleFont.entries.firstOrNull { it.value == source.titleFont } ?: CoverTitleFont.READING

/**
 * The cover the writer drew, or null when they drew none or a part of it is unknown to this
 * version of the app; the caller then draws the automatic cover, so nothing is ever blank.
 */
private fun drawnCover(source: CoverSource): CoverChoice? {
    if (!source.isDrawn || source.design == null) return null
    val background = CoverColour.fromKey(source.background) ?: return null
    val accent = CoverColour.fromKey(source.accent) ?: return null
    val look = CoverTitleLook.entries.firstOrNull { it.value == source.style } ?: CoverTitleLook.LABEL
    return CoverChoice(CoverPattern.fromKey(source.design), background, accent, look, fontOf(source))
}

/** The cover of a story shown on its own. */
fun coverFor(source: CoverSource): CoverChoice =
    drawnCover(source) ?: automaticCover(automaticPatterns(source.storyId, count = 1).first(), source)

/**
 * The covers of a row of stories, so two neighbours never share a pattern. It looks only at the
 * cover before, so the same row always looks the same and a longer row changes nothing before it.
 *
 * @param sources the stories in the row's order.
 * @return one cover per story, in the same order.
 */
fun coversForRow(sources: List<CoverSource>): List<CoverChoice> {
    val covers = mutableListOf<CoverChoice>()
    for (source in sources) {
        val patterns = automaticPatterns(source.storyId)
        val previousPattern = covers.lastOrNull()?.pattern
        val pattern = patterns.firstOrNull { it != previousPattern } ?: patterns.first()
        covers.add(drawnCover(source) ?: automaticCover(pattern, source))
    }
    return covers
}

/**
 * The writer's name as a cover shows it: the pen name, or "@handle" when they have none.
 *
 * @param handle the writer's username.
 * @param displayName the pen name, or the username when there is no pen name.
 */
fun coverWriterName(handle: String, displayName: String): String {
    val name = displayName.trim()
    return if (name == handle && !name.startsWith("@")) "@$name" else name
}
