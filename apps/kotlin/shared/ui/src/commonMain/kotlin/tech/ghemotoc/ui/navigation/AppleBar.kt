/*
 * What a page puts into Apple's own bar at the top of an iPhone or iPad: its title in the middle and
 * its buttons at the end, on the line of Apple's Back button (S1-E16-56).
 * Who calls it: ScreenTopBar and the buttons of a bar fill it in, through AppleBarParts.kt.
 * Who provides it: the iPhone bridge, for each screen on top of a tab, and for a place's first page while
 * an iPad's tabs stand at the top (S1-E16-68). NavigationHost.swift draws what it holds. Android and
 * every other first page have none and draw their own bar.
 * What it calls next: nothing.
 *
 * Why the page hands over words and icons, and not its drawing: Apple draws the bar and its glass, and
 * only Apple's own buttons can be pressed there.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf

/**
 * The title of a page.
 *
 * @property text the page's name.
 * @property subtitle a small line under it, such as the story it belongs to, or null.
 * @property language the language [text] is in, or null for the app's own.
 * @property isInButtonLetters true for a chapter's name, which is in the letters of the buttons (board B05).
 */
data class AppleBarTitle(val text: String, val subtitle: String?, val language: String?, val isInButtonLetters: Boolean)

/**
 * One button as Apple's bar draws it.
 *
 * @property place tells the buttons apart, and stays the same while a button changes.
 * @property icon the name of its line icon, or null for a button in words.
 * @property words what a button without an icon says.
 * @property spokenName what VoiceOver calls it.
 * @property isMain true for the page's main button, which is raspberry.
 * @property isResting true while the last press is being answered.
 * @property badge the number on it, such as "9+" on the Inbox, or null. VoiceOver hears it in [spokenName].
 */
data class AppleBarButton(
    val place: Int,
    val icon: String?,
    val words: String,
    val spokenName: String,
    val isMain: Boolean,
    val isResting: Boolean,
    val badge: String? = null,
)

/** What one page puts into the bar. */
class AppleBar {
    /** A button, what it does and where the page would have drawn it. */
    private class Spot(val button: AppleBarButton, val onPress: () -> Unit)

    private var owner: Any? = null
    private val spots = mutableStateMapOf<Int, Spot>()
    private val starts = mutableStateMapOf<Int, Float>()
    private var lastPlace = 0

    /** The title, or null while the page has none or says it itself. */
    var title: AppleBarTitle? by mutableStateOf(null)
        private set

    /** The buttons in the order the page draws them. */
    val buttons: List<AppleBarButton>
        get() = spots.entries.sortedWith(compareBy({ starts[it.key] ?: Float.MAX_VALUE }, { it.key })).map { it.value.button }

    /** Shows the title of [by], until it takes it away or another part of the page shows one. */
    fun show(by: Any, newTitle: AppleBarTitle?) {
        owner = by
        title = newTitle
    }

    /** Takes the title of [by] away, unless another one is shown already. */
    fun takeAway(by: Any) {
        if (owner === by) show(by, null)
    }

    /** A number for a new button. */
    fun newPlace(): Int = ++lastPlace

    /** Adds a button, or changes the one at its place. */
    fun put(button: AppleBarButton, onPress: () -> Unit) {
        spots[button.place] = Spot(button, onPress)
    }

    /** Where the page would have drawn the button at [place], which gives the order. */
    fun startsAt(place: Int, x: Float) {
        starts[place] = x
    }

    /** The button at [place] is gone. */
    fun remove(place: Int) {
        spots.remove(place)
        starts.remove(place)
    }

    /** The button at [place] was pressed in Apple's bar. A button that is gone or rests does nothing. */
    fun press(place: Int) {
        val spot = spots[place] ?: return
        if (!spot.button.isResting) spot.onPress()
    }
}

/** The bar Apple draws for this page, or null where the page draws its own. */
val LocalAppleBar = staticCompositionLocalOf<AppleBar?> { null }
