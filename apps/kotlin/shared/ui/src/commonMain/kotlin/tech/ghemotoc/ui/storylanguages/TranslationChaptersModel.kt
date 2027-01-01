/*
 * Keeps a story's chapters in one other language (S1-E16-40; the website's "Translate" page).
 * Who calls it: TranslationChaptersScreen.
 * What it calls next: StoryLanguagesRepository.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.LanguageAnswer
import tech.ghemotoc.data.StoryEdition
import tech.ghemotoc.data.TranslationChapter
import tech.ghemotoc.ui.library.LibraryPageLoader

/** The page. @property originalLanguage the language the story started in. */
data class TranslationPage(val edition: StoryEdition, val originalLanguage: String?, val chapters: List<TranslationChapter>)

/** The windows of the page. */
enum class TranslationWindow { Details, Remove }

/** The page's state. @param editionSlug the translation's own address. */
class TranslationChaptersModel(private val backend: GhemotocBackend, private val editionSlug: String) : ViewModel() {
    private val languages = backend.storyLanguages

    /** Loads the edition and its chapters. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { read() }

    private val startProblem = MutableStateFlow<DataProblem?>(null)
    private val change = MutableStateFlow<LanguageChange>(LanguageChange.None)
    private val openWindow = MutableStateFlow<TranslationWindow?>(null)
    private var isStarting = false

    /** Why the last chapter tapped couldn't be started, or null. */
    val couldNotStart: StateFlow<DataProblem?> = startProblem.asStateFlow()

    /** Where the button of the open window stands. */
    val saving: StateFlow<LanguageChange> = change.asStateFlow()

    /** The open window, or null. */
    val window: StateFlow<TranslationWindow?> = openWindow.asStateFlow()

    /** Opens the translation of [chapter], and starts it first when there is none. @param onReady gets its code. */
    fun translate(chapter: TranslationChapter, onReady: (String) -> Unit) {
        chapter.code?.let { return onReady(it) }
        if (isStarting) return
        isStarting = true
        startProblem.value = null
        viewModelScope.launch {
            when (val answer = languages.start(editionSlug, chapter.originalCode)) {
                is DataResult.Success -> onReady(answer.value)
                is DataResult.Failure -> startProblem.value = answer.problem
            }
            isStarting = false
        }
    }

    /** Opens a window. */
    fun open(window: TranslationWindow) {
        change.value = LanguageChange.None
        openWindow.value = window
    }

    /** Closes it. */
    fun close() {
        openWindow.value = null
    }

    /** Saves the title and the description in this language, and closes the window. */
    fun describe(title: String, blurb: String) = send({ languages.describe(editionSlug, title.trim(), blurb.trim()) }) {
        loader.reloadAfterChange()
    }

    /** Removes the language; it can come back for 30 days. */
    fun remove(onDone: () -> Unit) {
        // The original is a story of its own and is deleted in its settings.
        if (loader.content?.edition?.isOriginal != false) return
        send({ languages.remove(editionSlug) }, onDone)
    }

    /** Sends one change; [onDone] runs only when it happened. */
    private fun send(ask: suspend () -> LanguageAnswer, onDone: () -> Unit) {
        if (change.value == LanguageChange.Busy) return
        change.value = LanguageChange.Busy
        viewModelScope.launch {
            val answer = ask()
            if (answer is LanguageAnswer.Done) {
                change.value = LanguageChange.None
                close()
                onDone()
            } else {
                change.value = LanguageChange.Refused(answer)
            }
        }
    }

    private suspend fun read(): DataResult<TranslationPage> = coroutineScope {
        val chapters = async { languages.chapters(editionSlug) }
        val editions = when (val answer = languages.editions(editionSlug)) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value
        }
        val edition = editions.named(editionSlug) ?: return@coroutineScope DataResult.Failure(DataProblem.NotFound)
        when (val answer = chapters.await()) {
            is DataResult.Failure -> answer
            is DataResult.Success -> DataResult.Success(TranslationPage(edition, editions.original?.languageCode, answer.value))
        }
    }
}
