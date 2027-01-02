/*
 * What the page Character names keeps: which names it shows, and what the last press brought (S1-E16-83).
 * Who calls it: CharacterNamesScreen.
 * What it calls next: CharacterNamesRepository.
 */
package tech.ghemotoc.ui.names

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.CharacterName
import tech.ghemotoc.data.CharacterNamesRepository
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.data.NamesWish
import tech.ghemotoc.ui.state.PageLoader

/** How many names one press on "Show new names" asks for. */
private const val NEW_NAMES = 10

/** Which names the page shows. @property languageSlug such as "swedish", or null for any. */
internal data class NamesPlace(val kind: NamesKind, val languageSlug: String? = null)

/**
 * What the presses brought since the page came.
 *
 * @property card the name on the card, or null for the one the page came with.
 * @property wish what the questions asked for, or null before them: the card then follows the page's language.
 * @property names the list after "Show new names", or null for the page's own.
 * @property cardFailed the last press on the card brought nothing; @property listFailed the same for the list.
 */
internal data class NewNames(
    val card: CharacterName? = null,
    val wish: NamesWish? = null,
    val names: List<CharacterName>? = null,
    val cardFailed: Boolean = false,
    val listFailed: Boolean = false,
)

/** Keeps the page while a name is used or a letter is open. */
internal class NamesViewModel(backend: GhemotocBackend, language: String, first: NamesPlace) : ViewModel() {
    private val repository = CharacterNamesRepository(backend.calls, language)
    private val current = MutableStateFlow(first)
    private val pressed = MutableStateFlow(NewNames())

    /** The page. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) {
        repository.page(current.value.kind, current.value.languageSlug).orNotFound()
    }

    /** First or last names, and the language. */
    val place: StateFlow<NamesPlace> = current.asStateFlow()

    /** What the presses brought. */
    val news: StateFlow<NewNames> = pressed.asStateFlow()

    /** Shows other names; the ones on screen stay until they are here. */
    fun show(place: NamesPlace) {
        if (place == current.value) return
        current.value = place
        pressed.value = NewNames()
        loader.refresh()
    }

    /** Another name on the card. */
    fun surprise() = pick(pressed.value.wish)

    /** The answer to the questions. */
    fun help(wish: NamesWish) = pick(wish)

    private fun pick(wish: NamesWish?) {
        val at = current.value
        viewModelScope.launch {
            val next = repository.random(wish ?: NamesWish(at.kind, at.languageSlug), howMany = 1).firstName()
            // The page may have changed while the name was on its way.
            if (at != current.value) return@launch
            pressed.update {
                if (next == null) it.copy(cardFailed = true) else it.copy(card = next, wish = wish, cardFailed = false)
            }
        }
    }

    /** Other names in the list. */
    fun showNewNames() {
        val at = current.value
        viewModelScope.launch {
            val answer = repository.random(NamesWish(at.kind, at.languageSlug), NEW_NAMES)
            val next = (answer as? DataResult.Success)?.value?.takeIf { it.isNotEmpty() }
            if (at != current.value) return@launch
            pressed.update { if (next == null) it.copy(listFailed = true) else it.copy(names = next, listFailed = false) }
        }
    }
}

/** The one name that was asked for, or null. */
private fun DataResult<List<CharacterName>>.firstName(): CharacterName? = (this as? DataResult.Success)?.value?.firstOrNull()

/** An answer without a page, such as a language nobody has names for, as the problem it is. */
internal fun <T : Any> DataResult<T?>.orNotFound(): DataResult<T> = when (this) {
    is DataResult.Failure -> this
    is DataResult.Success -> value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
}
