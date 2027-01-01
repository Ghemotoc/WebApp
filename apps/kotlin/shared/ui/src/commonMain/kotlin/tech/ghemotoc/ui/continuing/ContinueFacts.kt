/*
 * Where the reader is in the story to continue: "Chapter 14 · 2 min left" (S1-E16-48).
 * Who calls it: ContinueBar on a phone, ContinueBox in a tablet's menu and ContinueReadingCard on Home,
 * which say the same.
 * What it calls next: ChapterMinutes, in the ContinueReadingKeeper that the frame provides.
 */
package tech.ghemotoc.ui.continuing

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.pluralStringResource
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.home.ContinueTarget
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.reader.minutesLeft
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__reader__minutesLeft
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.story.chapterTitle

/** The minutes the whole chapter takes, or null until they are known. */
@Composable
internal fun rememberMinutes(reading: ContinueReadingAnswer): Int? {
    val chapters = LocalContinueReading.current?.chapterMinutes ?: return null
    val slug = reading.story.slug
    val chapter = continueTarget(reading.place).chapterCode
    var minutes by remember(slug, chapter) { mutableStateOf(chapters.known(slug, chapter)) }
    LaunchedEffect(slug, chapter) { minutes = chapters.read(slug, chapter) }
    return minutes
}

/** "Chapter 14" and "2 min left"; the chapter alone while [minutes] isn't known. */
@Composable
internal fun placeFacts(story: StoryCardAnswer, target: ContinueTarget, minutes: Int?): List<String> =
    listOfNotNull(chapterName(story, target), timeLeft(minutes, target))

/** "Chapter 14", or a named part such as "Prologue". */
@Composable
private fun chapterName(story: StoryCardAnswer, target: ContinueTarget): String =
    chapterTitle(target.kind, target.kindNumber ?: 1, title = "", story.isPoetry)

/** "2 min left"; null while the minutes aren't known. */
@Composable
private fun timeLeft(minutes: Int?, target: ContinueTarget): String? {
    val left = minutes?.let { minutesLeft(it, (target.percentRead ?: 0).toDouble()) } ?: return null
    return pluralStringResource(Res.plurals.reading__reader__minutesLeft, left, left)
}
