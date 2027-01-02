/*
 * What a word means, for the card in the reader (S1-E4-18b; Robert, 16 Dec 2026).
 * Who calls it: WordLookUp in :shared:ui, when a reader selects one word.
 * What it calls next: POST /api/word-meaning on the website, which has the word lists (S1-E4-18a).
 *
 * Only the word and the story's language are sent, never the sentence, the story or who is reading. That
 * is why the question goes out without the sign-in. Nothing of it is logged or counted (Vera, 1 Jan 2027).
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.jsonObject
import tech.ghemotoc.core.api.WordMeaningRequest
import tech.ghemotoc.core.api.WordMeaningResponse

/** Where the website answers. */
private const val WORD_ADDRESS = "/api/word-meaning"

/** The English list; each further language adds its own (S1-E4-18c). */
private val OPEN_ENGLISH_WORDNET = WordList(
    language = "en",
    name = "Open English WordNet",
    address = "https://en-word.net/",
    license = "CC BY 4.0",
    licenseAddress = "https://creativecommons.org/licenses/by/4.0/",
)

/** The word lists, by the story's language as the website names it; "eng" is the classics' name for English. */
private val WORD_LISTS = mapOf("en" to OPEN_ENGLISH_WORDNET, "eng" to OPEN_ENGLISH_WORDNET)

/**
 * A word list. Its licence asks for its name under every definition (Laura, 1 Jan 2027).
 *
 * @property language how the website is asked for it.
 */
class WordList(
    val language: String,
    val name: String,
    val address: String,
    val license: String,
    val licenseAddress: String,
)

/** Looks words up. */
class WordMeaningRepository internal constructor(private val website: WebsiteCalls) {
    /** The word list for a story in [language], or null when there is none. */
    fun listFor(language: String): WordList? = WORD_LISTS[language]

    /** What [word] means, from [list]. */
    suspend fun meaningOf(word: String, list: WordList): DataResult<WordMeaningResponse> {
        val question = DataJson.encodeToJsonElement(
            WordMeaningRequest.serializer(),
            WordMeaningRequest(language = list.language, word = word),
        ).jsonObject
        return when (val answer = website.postAsNobody(WORD_ADDRESS, question)) {
            is DataResult.Failure -> answer
            is DataResult.Success -> {
                val meaning = if (answer.value.isSuccess) readWebsiteJson(WordMeaningResponse.serializer(), answer.value.body) else null
                meaning?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.ServerError)
            }
        }
    }
}
