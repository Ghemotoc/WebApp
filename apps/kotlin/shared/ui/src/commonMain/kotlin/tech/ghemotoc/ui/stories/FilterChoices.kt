/*
 * What a list of stories can be narrowed to, read from the database: the moods and the languages
 * stories are written in (S1-E5-16; S1-E16-18b).
 * Who calls it: SearchLoader, and the view model of a full list.
 * What it calls next: the moods table and story_languages_written_in().
 */
package tech.ghemotoc.ui.stories

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.StoryLanguagesWrittenInRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.Mood
import tech.ghemotoc.data.MoodsRepository
import tech.ghemotoc.data.PopularPlacesRepository

/**
 * The choices.
 *
 * @property moods in the site's order; empty until they are read.
 * @property languages the codes of the languages with at least one story the reader may see.
 * @property countries the codes of the countries Popular can be ranked by; only for that list.
 */
data class FilterChoices(
    val moods: List<Mood> = emptyList(),
    val languages: List<String> = emptyList(),
    val countries: List<String> = emptyList(),
)

/**
 * Reads them once, beside the list, which never waits for them.
 *
 * @param places reads the countries, for the Popular list; null for every other list.
 */
class FilterChoicesLoader(
    private val scope: CoroutineScope,
    private val moods: MoodsRepository,
    private val calls: DatabaseCalls,
    private val places: PopularPlacesRepository? = null,
) {
    private val current = MutableStateFlow(FilterChoices())
    private var reading: Job? = null

    /** What was read so far. */
    val choices: StateFlow<FilterChoices> = current.asStateFlow()

    /** Reads what is still missing; a try that failed is repeated the next time. */
    fun read() {
        if (reading?.isActive == true) return
        reading = scope.launch {
            if (places != null && current.value.countries.isEmpty()) {
                val countries = places.countries()
                current.update { it.copy(countries = countries) }
            }
            if (current.value.moods.isEmpty()) {
                val answer = moods.all()
                if (answer is DataResult.Success) current.update { it.copy(moods = answer.value) }
            }
            if (current.value.languages.isEmpty()) {
                val answer = calls.call(StoryLanguagesWrittenInRpc.NAME, null, StoryLanguagesWrittenInRpc.result)
                if (answer is DataResult.Success) current.update { it.copy(languages = answer.value) }
            }
        }
    }
}
