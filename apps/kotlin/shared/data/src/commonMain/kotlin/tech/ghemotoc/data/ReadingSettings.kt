/*
 * A reader's settings for chapter text, and the paper a chapter opens on (APPS-RS-1; stories
 * S1-E4-02 and IDEAS-1 on the website, src/features/reading/api/readingSettings.ts).
 * Who calls it: ReadingSettingsKeeper, the reader's Aa sheet and Settings › Reading.
 * What it calls next: the rules in tech.ghemotoc.core.rules (ReadingLook.kt).
 */
package tech.ghemotoc.data

import kotlinx.datetime.TimeZone
import kotlinx.datetime.toLocalDateTime
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.ReadingFont
import tech.ghemotoc.core.database.ReadingLineSpacing
import tech.ghemotoc.core.database.ReadingLineWidth
import tech.ghemotoc.core.database.ReadingPaper
import tech.ghemotoc.core.rules.LARGEST_TEXT_SIZE
import tech.ghemotoc.core.rules.SMALLEST_TEXT_SIZE
import tech.ghemotoc.core.rules.isInsideNightHours
import tech.ghemotoc.core.rules.minutesOf
import kotlin.time.Clock

/** Where the minutes left in a chapter show. */
enum class TimeLeftPlace {
    /** In the chapter bar. */
    Bar,

    /** At the foot of the page. */
    Page,
}

/**
 * One reader's settings; the values a new reader has are the defaults.
 *
 * @property textSize 14 to 28, or null to follow the device's own text size.
 * @property nightByClock Black paper between [nightFrom] and [nightUntil].
 * @property nightFrom "HH:MM" on the device's clock, or null until the reader sets it.
 * @property nightUntil "HH:MM"; earlier than [nightFrom] means past midnight.
 * @property readingRuler a soft band over the line being read.
 * @property sidePanel Contents, Characters and notes beside the page on wide windows.
 */
data class ReadingSettings(
    val font: ReadingFont = ReadingFont.SERIF,
    val textSize: Int? = null,
    val lineSpacing: ReadingLineSpacing = ReadingLineSpacing.NORMAL,
    val lineWidth: ReadingLineWidth = ReadingLineWidth.MEDIUM,
    val paper: ReadingPaper = ReadingPaper.WHITE,
    val nightByClock: Boolean = false,
    val nightFrom: String? = null,
    val nightUntil: String? = null,
    val readingRuler: Boolean = false,
    val timeLeft: TimeLeftPlace = TimeLeftPlace.Bar,
    val sidePanel: Boolean = true,
)

/**
 * The paper an open chapter shows.
 * @param openedAtMinutes when the chapter was opened, from [minutesIntoTheDay].
 * @param pickedByHand a paper picked in this chapter; it wins until the next chapter opens.
 */
fun chapterPaper(settings: ReadingSettings, openedAtMinutes: Int, pickedByHand: ReadingPaper?): ReadingPaper {
    val isNight = settings.nightByClock &&
        isInsideNightHours(openedAtMinutes, settings.nightFrom, settings.nightUntil)
    return when {
        pickedByHand != null -> pickedByHand
        isNight -> ReadingPaper.BLACK
        else -> settings.paper
    }
}

/** The time on the device's clock, in minutes since midnight. Nothing about it is sent anywhere. */
fun minutesIntoTheDay(): Int {
    val time = Clock.System.now().toLocalDateTime(TimeZone.currentSystemDefault()).time
    return time.toSecondOfDay() / SECONDS_IN_A_MINUTE
}

private const val SECONDS_IN_A_MINUTE = 60

/**
 * The settings as the reading_settings table holds them; the copy on the device has the same shape.
 * The choices are plain words here, so a choice added later by the website reads as the default
 * instead of stopping an older app from reading the row.
 */
@Serializable
internal data class StoredReadingSettings(
    val font: String? = null,
    @SerialName("text_size") val textSize: Int? = null,
    @SerialName("line_spacing") val lineSpacing: String? = null,
    @SerialName("line_width") val lineWidth: String? = null,
    val paper: String? = null,
    @SerialName("night_by_clock") val nightByClock: Boolean = false,
    @SerialName("night_from") val nightFrom: String? = null,
    @SerialName("night_until") val nightUntil: String? = null,
    @SerialName("reading_ruler") val readingRuler: Boolean = false,
    @SerialName("time_left") val timeLeft: String? = null,
    @SerialName("side_panel") val sidePanel: Boolean = true,
) {
    /** A full, valid set: anything that doesn't fit takes its default. */
    fun toSettings(): ReadingSettings {
        val base = ReadingSettings()
        return ReadingSettings(
            font = choiceOf(font, base.font),
            textSize = textSize?.takeIf { it in SMALLEST_TEXT_SIZE..LARGEST_TEXT_SIZE },
            lineSpacing = choiceOf(lineSpacing, base.lineSpacing),
            lineWidth = choiceOf(lineWidth, base.lineWidth),
            paper = choiceOf(paper, base.paper),
            nightByClock = nightByClock,
            nightFrom = shortTime(nightFrom),
            nightUntil = shortTime(nightUntil),
            readingRuler = readingRuler,
            timeLeft = if (timeLeft == PAGE_WORD) TimeLeftPlace.Page else TimeLeftPlace.Bar,
            sidePanel = sidePanel,
        )
    }
}

/** How the settings are stored. */
internal fun ReadingSettings.toStored(): StoredReadingSettings =
    StoredReadingSettings(
        font = databaseWord(font),
        textSize = textSize,
        lineSpacing = databaseWord(lineSpacing),
        lineWidth = databaseWord(lineWidth),
        paper = databaseWord(paper),
        nightByClock = nightByClock,
        nightFrom = nightFrom,
        nightUntil = nightUntil,
        readingRuler = readingRuler,
        timeLeft = if (timeLeft == TimeLeftPlace.Page) PAGE_WORD else BAR_WORD,
        sidePanel = sidePanel,
    )

/** The two words the table's check constraint allows for time_left. */
private const val PAGE_WORD = "page"
private const val BAR_WORD = "bar"

private const val SHORT_TIME_LENGTH = 5

/** "22:30:00" as "22:30"; null when it isn't a time. */
private fun shortTime(stored: String?): String? =
    stored?.takeIf { minutesOf(it) != null }?.take(SHORT_TIME_LENGTH)

/** The word the database uses for a choice: the generated names are its words in capitals. */
private fun databaseWord(choice: Enum<*>): String = choice.name.lowercase()

/** The choice a stored [word] names, or [default] when there is none by that name. */
private inline fun <reified Choice : Enum<Choice>> choiceOf(word: String?, default: Choice): Choice =
    enumValues<Choice>().firstOrNull { databaseWord(it) == word } ?: default
