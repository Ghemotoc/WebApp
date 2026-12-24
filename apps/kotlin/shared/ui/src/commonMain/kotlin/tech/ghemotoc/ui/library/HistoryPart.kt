/*
 * Reading days and the stories read lately (APPS-LIB-1; board X18).
 * Who calls it: LibraryScreen.
 * What it calls next: ReadingDaysBox, and the chapter route where a story stopped.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__onDevice__computer
import tech.ghemotoc.ui.resources.appLibrary__onDevice__phone
import tech.ghemotoc.ui.resources.appLibrary__onDevice__tablet
import tech.ghemotoc.ui.resources.appLibrary__poemNumber
import tech.ghemotoc.ui.resources.appLibrary__readLately
import tech.ghemotoc.ui.resources.appLibrary__readLatelyNote
import tech.ghemotoc.ui.resources.library__lists__page__chapterNumberOnly
import tech.ghemotoc.ui.resources.library__shelves__empty__reading
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.chapterNameInSentence
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The chart, while reading days are on, then the stories, the latest first. */
internal fun LazyListScope.historyPart(member: LibraryContent.Member, open: (AppRoute) -> Unit) {
    val days = member.readingDays
    if (days != null) {
        item(key = "days") { PageSection { ReadingDaysBox(days) } }
    }
    val stories = member.overview.readLately
    item(key = "lately") { PageSection(top = GhemotocSpace.section) { ReadLatelyHeading(isEmpty = stories.isEmpty()) } }
    items(stories, key = { it.story.id }) { recent ->
        PageSection(top = GhemotocSpace.none) {
            StoryRow(
                recent.story,
                meta = stoppedLine(recent),
                onOpen = { open(AppRoute.Chapter(recent.story.slug, recent.place.chapterCode)) },
                end = timeAtEnd(recent.place.savedAt),
            )
        }
    }
}

/** "Read lately", and what the lines say or how the list fills. */
@Composable
private fun ReadLatelyHeading(isEmpty: Boolean) {
    Column {
        SectionTitle(stringResource(Res.string.appLibrary__readLately))
        if (isEmpty) {
            PageText(stringResource(Res.string.library__shelves__empty__reading))
        } else {
            MetaText(stringResource(Res.string.appLibrary__readLatelyNote))
        }
    }
}

/** "Chapter 14 · on a phone". */
@Composable
private fun stoppedLine(recent: RecentStoryAnswer): String {
    val place = recent.place
    val device = deviceWords(place.deviceKind)?.let { stringResource(it) }
    return metaLine(chapterWords(recent.story, place.kind, place.kindNumber), device)
}

/** "Chapter 14", "Poem 3" or "Prologue". */
@Composable
internal fun chapterWords(story: StoryCardAnswer, kind: String, number: Int?): String = when {
    // The names are written for the middle of a sentence; here they begin a line.
    number == null -> stringResource(chapterNameInSentence(kind)).replaceFirstChar { it.uppercase() }
    story.isPoetry -> stringResource(Res.string.appLibrary__poemNumber, number)
    else -> stringResource(Res.string.library__lists__page__chapterNumberOnly, number)
}

/** The kind of device a story was last read on; null for one this version doesn't know. */
private fun deviceWords(deviceKind: String?): StringResource? = when (deviceKind) {
    "phone" -> Res.string.appLibrary__onDevice__phone
    "tablet" -> Res.string.appLibrary__onDevice__tablet
    "computer" -> Res.string.appLibrary__onDevice__computer
    else -> null
}
