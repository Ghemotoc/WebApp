/*
 * The Genres and Moods fields of a story (S1-E16-96; the website's GenrePickerField.tsx and
 * MoodPickerField.tsx).
 * Who calls it: step 2 of a new story, and the Genres and Moods windows of Story settings.
 * What it calls next: the rules in StoryGenres.kt of :shared:data. The database has the last word.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.input.ImeAction
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.Genre
import tech.ghemotoc.data.MOST_GENRES
import tech.ghemotoc.data.MOST_MOODS
import tech.ghemotoc.data.Mood
import tech.ghemotoc.data.genreNamed
import tech.ghemotoc.data.genresToOffer
import tech.ghemotoc.data.needsAdultRating
import tech.ghemotoc.data.toggledMood
import tech.ghemotoc.ui.components.AddChip
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.RemoveChip
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.writing__genres__addSuggested
import tech.ghemotoc.ui.resources.writing__genres__full
import tech.ghemotoc.ui.resources.writing__genres__hint
import tech.ghemotoc.ui.resources.writing__genres__label
import tech.ghemotoc.ui.resources.writing__genres__needsAdultRating
import tech.ghemotoc.ui.resources.writing__genres__remove
import tech.ghemotoc.ui.resources.writing__genres__search
import tech.ghemotoc.ui.resources.writing__genres__unknown
import tech.ghemotoc.ui.resources.writing__moods__full
import tech.ghemotoc.ui.resources.writing__moods__hint
import tech.ghemotoc.ui.resources.writing__moods__label
import tech.ghemotoc.ui.resources.writing__moods__loadFailed
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * What the two fields choose from.
 *
 * @property genres the genres this member may read; empty while they load.
 * @property genreUse how many stories carry each genre, for the first suggestions.
 * @property moods the moods, or empty while they load.
 * @property areMoodsLost true when the moods couldn't be read.
 */
data class StoryChoiceLists(
    val genres: List<Genre> = emptyList(),
    val genreUse: Map<String, Int> = emptyMap(),
    val moods: List<Mood> = emptyList(),
    val areMoodsLost: Boolean = false,
)

/**
 * Up to three genres as chips, a field to search them and chips to add with a tap.
 *
 * @param rating the story's rating so far, so the field can say when a genre needs the Adult one.
 */
@Composable
internal fun GenresField(chosen: List<String>, lists: StoryChoiceLists, rating: StoryRating?, onChange: (List<String>) -> Unit) {
    var typed by rememberSaveable { mutableStateOf("") }
    var isUnknown by rememberSaveable { mutableStateOf(false) }
    val language = interfaceLanguage()
    val name = stringResource(Res.string.writing__genres__label)
    val add = { genre: Genre ->
        typed = ""
        isUnknown = false
        onChange(chosen + genre.slug)
    }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(name)
        ChosenGenres(chosen, lists.genres, language) { onChange(chosen - it) }
        if (chosen.size < MOST_GENRES) {
            FieldBox(
                typed,
                onValueChange = { text ->
                    isUnknown = false
                    typed = text
                },
                spokenName = name,
                typing = FieldTyping(
                    KeyboardOptions(imeAction = ImeAction.Done),
                    onKeyboardDone = {
                        val genre = genreNamed(lists.genres, chosen, typed, language)
                        if (genre != null) add(genre) else isUnknown = typed.isNotBlank()
                    },
                ),
                placeholder = stringResource(Res.string.writing__genres__search),
            )
        }
        GenreLines(chosen, lists.genres, rating, isUnknown)
        ChipRow {
            genresToOffer(lists.genres, chosen, typed, language, lists.genreUse).forEach { genre ->
                val shown = genre.nameIn(language)
                AddChip(shown, stringResource(Res.string.writing__genres__addSuggested, shown)) { add(genre) }
            }
        }
    }
}

/** The chosen genres; one the member may not read (an 18+ one) is left out, as on the website. */
@Composable
private fun ChosenGenres(chosen: List<String>, genres: List<Genre>, language: String, onRemove: (String) -> Unit) {
    val shown = chosen.mapNotNull { slug -> genres.firstOrNull { it.slug == slug } }
    if (shown.isEmpty()) return
    ChipRow {
        shown.forEach { genre ->
            val name = genre.nameIn(language)
            RemoveChip(name, stringResource(Res.string.writing__genres__remove, name)) { onRemove(genre.slug) }
        }
    }
}

/** How many are picked, and what stands in the way. */
@Composable
private fun GenreLines(chosen: List<String>, genres: List<Genre>, rating: StoryRating?, isUnknown: Boolean) {
    if (isUnknown) ProblemLine(stringResource(Res.string.writing__genres__unknown))
    if (needsAdultRating(genres, chosen, rating)) HintLine(stringResource(Res.string.writing__genres__needsAdultRating))
    HintLine(
        if (chosen.size >= MOST_GENRES) {
            stringResource(Res.string.writing__genres__full, MOST_GENRES)
        } else {
            stringResource(Res.string.writing__genres__hint, chosen.size, MOST_GENRES)
        },
    )
}

/** The moods as chips; at most two are on. */
@Composable
internal fun MoodsField(chosen: List<String>, lists: StoryChoiceLists, onChange: (List<String>) -> Unit) {
    val language = interfaceLanguage()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(stringResource(Res.string.writing__moods__label))
        ChipRow {
            lists.moods.forEach { mood ->
                Chip(mood.nameIn(language), isOn = mood.slug in chosen) { onChange(toggledMood(chosen, mood.slug)) }
            }
        }
        if (lists.areMoodsLost) ProblemLine(stringResource(Res.string.writing__moods__loadFailed))
        HintLine(
            if (chosen.size >= MOST_MOODS) {
                stringResource(Res.string.writing__moods__full, MOST_MOODS)
            } else {
                stringResource(Res.string.writing__moods__hint, MOST_MOODS)
            },
        )
    }
}
