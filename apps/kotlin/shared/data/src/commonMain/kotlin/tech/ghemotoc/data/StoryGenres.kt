/*
 * The rules of the Genres and Moods fields of a story (S1-E16-96; the website's
 * src/features/writing/lib/genreChoices.ts and moodChoices.ts).
 * Who calls it: GenreMoodFields.kt in :shared:ui. Pure functions. The database checks the lists
 * again (set_my_story_genres() and set_my_story_moods()); these only keep the screen tidy.
 */
package tech.ghemotoc.data

import tech.ghemotoc.core.database.StoryRating

/** The most genres a story has (the database's stories_genre_slugs_are_keys). */
const val MOST_GENRES: Int = 3

/** The most moods a story has (the database's stories_mood_slugs_are_keys). */
const val MOST_MOODS: Int = 2

/** How many genres are offered while the field is empty (the website shows five). */
private const val MOST_SUGGESTED_GENRES = 5

/** How many genres are offered while the writer types. */
private const val MOST_MATCHING_GENRES = 8

/**
 * The genres to offer under the field: the ones that match what is typed, or else the most used
 * ([storyCounts] by slug), with the list's order breaking ties. None once the story has three.
 *
 * @param language the app's language, in which the names are compared.
 */
fun genresToOffer(
    genres: List<Genre>,
    chosen: List<String>,
    typed: String,
    language: String,
    storyCounts: Map<String, Int> = emptyMap(),
): List<Genre> {
    if (chosen.size >= MOST_GENRES) return emptyList()
    val free = genres.filter { it.slug !in chosen }
    val letters = typed.trim().inPlainLetters()
    if (letters.isEmpty()) return free.sortedByDescending { storyCounts[it.slug] ?: 0 }.take(MOST_SUGGESTED_GENRES)
    // The ones that begin with the letters come first.
    return free.filter { letters in it.nameIn(language).inPlainLetters() }
        .sortedBy { !it.nameIn(language).inPlainLetters().startsWith(letters) }
        .take(MOST_MATCHING_GENRES)
}

/** The free genre whose name is [typed], in any case and with or without accents; or null. */
fun genreNamed(genres: List<Genre>, chosen: List<String>, typed: String, language: String): Genre? {
    val letters = typed.trim().inPlainLetters()
    return genres.firstOrNull { it.slug !in chosen && it.nameIn(language).inPlainLetters() == letters }
}

/** True when a chosen genre needs the Adult rating and [rating] isn't it; also before one is picked. */
fun needsAdultRating(genres: List<Genre>, chosen: List<String>, rating: StoryRating?): Boolean =
    rating != StoryRating.V18_PLUS && genres.any { it.slug in chosen && it.minimumRating == StoryRating.V18_PLUS }

/** The moods after a press: off when it was on, on while there is room, otherwise as they were. */
fun toggledMood(chosen: List<String>, slug: String): List<String> = when {
    slug in chosen -> chosen - slug
    chosen.size >= MOST_MOODS -> chosen
    else -> chosen + slug
}
