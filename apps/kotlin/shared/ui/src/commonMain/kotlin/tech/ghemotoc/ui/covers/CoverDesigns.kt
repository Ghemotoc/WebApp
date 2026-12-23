/*
 * The cover designs and colours the apps draw (APPS-HUB-1; Kotlin port of the website's
 * src/components/covers/coverDesigns.ts, so a story has the same cover on every screen).
 * Who calls it: CoverChoice.kt (which cover a story gets) and StoryCover.kt (the drawing).
 * What it calls next: nothing.
 *
 * Change coverDesigns.ts first, then here: the twelve colours and the designs' default colours are
 * the website's (Robert, 4 Dec 2026). Colours a story could hold before the new look are left out,
 * because the database moved every story to the twelve (migration newlook_1b_cover_map).
 */
package tech.ghemotoc.ui.covers

import androidx.compose.ui.graphics.Color

/** Revolver, the dark words on a light cover and on the paper label. */
internal val CoverDarkInk = Color(0xFF2A0E33)

/** The paper of the label that holds the title. */
internal val CoverPaper = Color(0xFFFFFDF8)

/** The short line above the writer's name on a label. */
internal val CoverRaspberry = Color(0xFFCA064B)

/** Ink at night, so the cover stands off the black page (the website's --cover-ink). */
private val InkAtNight = Color(0xFF3A1547)

/**
 * One of the twelve cover colours.
 *
 * @property key the name the database stores.
 * @property hasWhiteWords true on the five dark colours, false on the seven light ones; every
 *   pair reads at 5:1 or more.
 */
enum class CoverColour(val key: String, private val colour: Color, val hasWhiteWords: Boolean) {
    INK("ink", Color(0xFF2A0E33), hasWhiteWords = true),
    VIOLET("violet", Color(0xFF8E1AE7), hasWhiteWords = true),
    RASPBERRY("raspberry", Color(0xFFCA064B), hasWhiteWords = true),
    CORAL("coral", Color(0xFFFF6B4A), hasWhiteWords = false),
    ORANGE("orange", Color(0xFFFF8A1F), hasWhiteWords = false),
    YELLOW("yellow", Color(0xFFF5C700), hasWhiteWords = false),
    GREEN("green", Color(0xFF00804F), hasWhiteWords = true),
    TURQUOISE("turquoise", Color(0xFF11D8C6), hasWhiteWords = false),
    SKY("sky", Color(0xFFB4E8FF), hasWhiteWords = false),
    BLUE("blue", Color(0xFF1C51FF), hasWhiteWords = true),
    LILAC("lilac", Color(0xFFC8A6FF), hasWhiteWords = false),
    PINK("pink", Color(0xFFFFD3F0), hasWhiteWords = false),
    ;

    /** The colour to paint; only Ink changes at night. */
    fun paint(isNight: Boolean): Color = if (this == INK && isNight) InkAtNight else colour

    /** The words' colour when they sit straight on this colour. */
    val words: Color get() = if (hasWhiteWords) Color.White else CoverDarkInk

    companion object {
        /** The colour with that [key], or null for one this version of the app doesn't know. */
        fun fromKey(key: String?): CoverColour? = entries.firstOrNull { it.key == key }
    }
}

/**
 * A pattern drawn behind the label.
 *
 * @property key the name the database stores.
 * @property isAutomatic true for the seven patterns an automatic cover may take. Their order here
 *   is the website's and must not change: a story's hash picks by position.
 */
enum class CoverPattern(
    val key: String,
    val background: CoverColour,
    val accent: CoverColour,
    val isAutomatic: Boolean,
) {
    STRIPES("stripes", CoverColour.INK, CoverColour.YELLOW, isAutomatic = true),
    DOTS("dots", CoverColour.PINK, CoverColour.VIOLET, isAutomatic = true),
    GRID("grid", CoverColour.SKY, CoverColour.PINK, isAutomatic = true),
    WAVES("waves", CoverColour.SKY, CoverColour.VIOLET, isAutomatic = true),
    STARRY("starry", CoverColour.INK, CoverColour.YELLOW, isAutomatic = true),
    SPARKLES("sparkles", CoverColour.SKY, CoverColour.VIOLET, isAutomatic = true),
    TWO_TONE("twotone", CoverColour.PINK, CoverColour.INK, isAutomatic = true),
    ARCHES("arches", CoverColour.INK, CoverColour.VIOLET, isAutomatic = false),
    RINGS("rings", CoverColour.VIOLET, CoverColour.PINK, isAutomatic = false),
    FOREST_WAVES("forestwaves", CoverColour.SKY, CoverColour.INK, isAutomatic = false),
    BLUSH_DOTS("blushdots", CoverColour.PINK, CoverColour.INK, isAutomatic = false),
    SKY_LINES("skylines", CoverColour.SKY, CoverColour.VIOLET, isAutomatic = false),
    GOLD_GRID("goldgrid", CoverColour.YELLOW, CoverColour.SKY, isAutomatic = false),
    ;

    companion object {
        /** The pattern with that [key], or null for a plain colour. */
        fun fromKey(key: String?): CoverPattern? = entries.firstOrNull { it.key == key }

        /** The patterns an automatic cover may take, in the website's order. */
        val automatic: List<CoverPattern> = entries.filter { it.isAutomatic }
    }
}
