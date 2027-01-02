/*
 * Which word the reader selected, and what is known about it (S1-E4-18b; boards B12 to B12e).
 * Who calls it: PassageTools shows the card while there is a look-up; ReaderViewModel makes one for a
 * story whose language has a word list.
 * What it calls next: WordMeaningRepository in :shared:data.
 */
package tech.ghemotoc.ui.words

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.time.Duration.Companion.milliseconds
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import tech.ghemotoc.core.api.WordMeaningResponse
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.WordList
import tech.ghemotoc.data.WordMeaningRepository

/** A quick answer shows at once; only a slower one says that we are looking (Sasha, 2 Jan 2027). */
private val QUIET_TIME = 300.milliseconds

/** What the card says. */
sealed interface WordState {
    /** Asked a moment ago: nothing shows yet. */
    data object JustAsked : WordState

    /** Still asking. */
    data object Looking : WordState

    /** The list doesn't have the word. */
    data object NotFound : WordState

    /** No answer came. */
    data object Failed : WordState

    /** The word's [meaning]. */
    data class Found(val meaning: WordMeaningResponse) : WordState
}

/**
 * The one word in selected [text], without the signs around it: "kettle" for "“kettle,”". An apostrophe or a
 * hyphen inside it stays.
 *
 * @return null for two words or more, and for signs alone.
 */
fun oneWordIn(text: String): String? {
    val word = text.trim { !it.isLetterOrDigit() }
    return word.takeIf { it.isNotEmpty() && it.none(Char::isWhitespace) }
}

/** What ends a word: spaces, dashes, slashes and three dots. An apostrophe or a short hyphen doesn't. */
private val BETWEEN_WORDS = Regex("[\\s\u2013\u2014\u2026/]+|\\.{2,}")

/**
 * The words of [text] in its own order, each of them once, without the signs around them (S1-E16-91).
 * Numbers alone are left out, because no word list explains them.
 */
fun wordsToLookUp(text: String): List<String> =
    text.split(BETWEEN_WORDS)
        .mapNotNull(::oneWordIn)
        .filter { it.any(Char::isLetter) }
        .distinctBy { it.lowercase() }

/**
 * Looks up one word at a time.
 *
 * @param scope runs the question.
 * @property list the words of the story's language.
 */
@Stable
class WordLookUp(
    private val scope: CoroutineScope,
    private val repository: WordMeaningRepository,
    val list: WordList,
) {
    private var asked: String? by mutableStateOf(null)
    private var state: WordState by mutableStateOf(WordState.JustAsked)
    private var question: Job? = null

    /** What the card says about [word]; an answer about the word before it never shows. */
    fun stateOf(word: String): WordState = if (word == asked) state else WordState.JustAsked

    /** Asks for [word]. A question about an earlier word is dropped. */
    fun ask(word: String) {
        question?.cancel()
        asked = word
        state = WordState.JustAsked
        question = scope.launch {
            val waiting = launch {
                delay(QUIET_TIME)
                state = WordState.Looking
            }
            val answer = repository.meaningOf(word, list)
            waiting.cancel()
            state = when (answer) {
                is DataResult.Failure -> WordState.Failed
                is DataResult.Success -> if (answer.value.groups.isEmpty()) WordState.NotFound else WordState.Found(answer.value)
            }
        }
    }
}
