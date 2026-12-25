/*
 * What a reader does with a recipe or a guide: the servings, the ticks, the timers and the step in
 * Cook view (S1-E16-26; the website's useRecipeTicks.ts and cookViewMemory.ts). All of it stays on
 * this phone; nothing is sent anywhere.
 * Who calls it: readerText() makes it; LayoutRowViews and CookView read and change it.
 * What it calls next: DeviceNotes. Tested in CookStateTest.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.rules.clampServings
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.ui.platform.DeviceNotes

/** How long a recipe remembers its step, timers and servings: 12 hours, as on the website. */
internal const val COOK_MEMORY_MILLIS = 12 * 60 * 60 * 1000L

/**
 * What the phone remembers of one recipe in use.
 *
 * @property step the step in Cook view, from 0.
 * @property isCooking whether Cook view was open.
 * @property servings what the reader picked, or null for the recipe's own.
 * @property timers by the place of their step.
 * @property savedAt when, in milliseconds of the clock.
 */
@Serializable
internal data class CookMemory(
    val step: Int = 0,
    val isCooking: Boolean = false,
    val servings: Double? = null,
    val timers: Map<Int, StepTimer> = emptyMap(),
    val savedAt: Long = 0,
)

private val placeList = ListSerializer(Int.serializer())

/**
 * A recipe or a guide in use.
 *
 * @param chapterId whose ticks and step these are.
 * @param writtenServes how many the recipe is written for; 0 when the writer didn't say.
 * @param clock the time now in milliseconds; a test passes its own.
 */
class CookState(
    private val chapterId: String,
    val writtenServes: Double,
    private val notes: DeviceNotes,
    private val clock: () -> Long,
) {
    private val cookNote = "cook-view:$chapterId"
    private var memory by mutableStateOf(rememberedCooking())
    private var ticks by mutableStateOf(TickList.entries.associateWith { rememberedTicks(it) })

    /** The moment the timers on screen are drawn for. */
    var now by mutableLongStateOf(clock())
        private set

    /** The step the page should show, after Cook view closed on it; null once it does. */
    var stepToShow by mutableStateOf<Int?>(null)
        private set

    /** The servings the amounts are for. */
    val servings: Double get() = memory.servings ?: writtenServes

    /** The step in Cook view, from 0. */
    val step: Int get() = memory.step

    /** Whether Cook view is open. */
    val isCooking: Boolean get() = memory.isCooking

    /** Whether a timer is counting down. */
    val hasRunningTimer: Boolean get() = memory.timers.values.any { it.phaseAt(now) == TimerPhase.RUNNING }

    /** The steps whose timer was started, in order. */
    val startedTimers: List<Int> get() = memory.timers.keys.sorted()

    /** One serving [by] more or less, from 1 to 99. */
    fun changeServings(by: Int) = keep(memory.copy(servings = clampServings(servings + by).toDouble()))

    /** Opens Cook view on the step the reader was on. */
    fun openCookView() = keep(memory.copy(isCooking = true))

    /** Another step came on screen. */
    fun goToStep(step: Int) = keep(memory.copy(step = step))

    /** Closes Cook view; the page then shows the same step. The timers go on. */
    fun closeCookView() {
        stepToShow = memory.step
        keep(memory.copy(isCooking = false))
    }

    /** The page shows the step now. */
    fun stepShown() {
        stepToShow = null
    }

    /** The timer of the step at [place], started or not. */
    fun timerOf(place: Int, minutes: Int): StepTimer = memory.timers[place] ?: StepTimer(minutes)

    /** A press on that timer. */
    fun pressTimer(place: Int, minutes: Int) {
        now = clock()
        keep(memory.copy(timers = memory.timers + (place to timerOf(place, minutes).pressed(now))))
    }

    /**
     * Looks at the clock again.
     *
     * @return true when a timer ended since the last look.
     */
    fun lookAtClock(): Boolean {
        val before = now
        now = clock()
        return memory.timers.values.any { it.phaseAt(before) == TimerPhase.RUNNING && it.phaseAt(now) == TimerPhase.DONE }
    }

    /** Whether the thing at [place] of [list] is ticked. */
    fun isTicked(list: TickList, place: Int): Boolean = place in ticks.getValue(list)

    /** Ticks it, or takes the tick away. */
    fun tick(list: TickList, place: Int, isOn: Boolean) {
        val places = if (isOn) ticks.getValue(list) + place else ticks.getValue(list) - place
        ticks = ticks + (list to places)
        notes.write(tickNote(list), if (places.isEmpty()) null else DataJson.encodeToString(placeList, places.sorted()))
    }

    private fun tickNote(list: TickList) = "ticks:$chapterId:${list.key}"

    private fun rememberedTicks(list: TickList): Set<Int> = readNote(tickNote(list), placeList).orEmpty().toSet()

    /** The step, timers and servings of the last 12 hours; anything older starts again. */
    private fun rememberedCooking(): CookMemory {
        val saved = readNote(cookNote, CookMemory.serializer()) ?: return CookMemory()
        if (clock() - saved.savedAt <= COOK_MEMORY_MILLIS) return saved
        notes.write(cookNote, null)
        return CookMemory()
    }

    private fun keep(changed: CookMemory) {
        memory = changed.copy(savedAt = clock())
        notes.write(cookNote, DataJson.encodeToString(CookMemory.serializer(), memory))
    }

    /** A note this version can't read counts as none. */
    private fun <T> readNote(name: String, serializer: KSerializer<T>): T? {
        val saved = notes.read(name) ?: return null
        return try {
            DataJson.decodeFromString(serializer, saved)
        } catch (_: SerializationException) {
            null
        }
    }
}
