/*
 * What our Search page and Apple's own search field at the foot of an iPhone tell each other (S1-E16-65).
 * Who calls it: SearchScreen writes into it; AppleSearchField.swift draws what it holds and hands back what
 * the reader types.
 * Who provides it: the iPhone bridge, for the Search tab. An iPad and Android have none and draw our own
 * field at the top of the page.
 * What it calls next: SearchFieldActions, the same actions our own field has.
 */
package tech.ghemotoc.ui.search

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf

/**
 * Words the page itself writes into the field once a search starts, such as a recent search that was
 * tapped. The keyboard goes then, so the results have the whole page.
 *
 * @property number grows each time, so the same words twice are still news.
 */
data class AppleSearchStarted(val text: String, val number: Int)

/**
 * What Apple's field shows.
 *
 * @property example the grey words in the empty field.
 * @property started the last search that started, or null before the first.
 */
data class AppleSearchShown(val example: String, val started: AppleSearchStarted? = null)

/** Apple's field, as the page sees it. */
class AppleSearch {
    private var actions: SearchFieldActions? = null
    private var typed = ""

    /** What the field shows now. */
    var shown: AppleSearchShown by mutableStateOf(AppleSearchShown(example = ""))
        private set

    /** The page is on screen: these are its words and what it does. */
    fun connect(example: String, pageActions: SearchFieldActions) {
        actions = pageActions
        shown = shown.copy(example = example)
    }

    /**
     * The reader typed, or emptied the field. Nothing is searched yet (Robert, 25 December 2026).
     * iOS also calls it when nothing changed; then the page hears nothing.
     *
     * @return the words the field keeps, cut where our own field would stop too.
     */
    fun type(text: String): String {
        val kept = text.take(LONGEST_TERM)
        if (kept != typed) {
            typed = kept
            actions?.type?.invoke(kept)
        }
        return kept
    }

    /** The reader pressed search on the keyboard. */
    fun search() {
        actions?.search?.invoke()
    }

    /** A search for [text] started, from the keyboard or from a tap on the page. */
    fun started(text: String) {
        typed = text
        shown = shown.copy(started = AppleSearchStarted(text, number = (shown.started?.number ?: 0) + 1))
    }
}

/** Apple's field for this page, or null where the page draws its own. */
val LocalAppleSearch = staticCompositionLocalOf<AppleSearch?> { null }
