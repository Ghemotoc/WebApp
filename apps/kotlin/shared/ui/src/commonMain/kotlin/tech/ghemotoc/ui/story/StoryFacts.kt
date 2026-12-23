/*
 * The facts of a story as labels and values (APPS-HUB-2; its own file since S1-E16-18c).
 * Who calls it: StoryDetails.
 * What it calls next: StoryWords for the values.
 */
package tech.ghemotoc.ui.story

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ClassicAuthorAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__category
import tech.ghemotoc.ui.resources.appStory__length
import tech.ghemotoc.ui.resources.appStory__moods
import tech.ghemotoc.ui.resources.appStory__status
import tech.ghemotoc.ui.resources.editions__about__alsoIn
import tech.ghemotoc.ui.resources.editions__about__translator
import tech.ghemotoc.ui.resources.editions__alsoInOriginal
import tech.ghemotoc.ui.resources.reading__storyPage__aiLabel
import tech.ghemotoc.ui.resources.reading__storyPage__authorHeading
import tech.ghemotoc.ui.resources.reading__storyPage__fanFictionLabel
import tech.ghemotoc.ui.resources.reading__storyPage__firstPublishedLabel
import tech.ghemotoc.ui.resources.reading__storyPage__languageLabel
import tech.ghemotoc.ui.resources.reading__storyPage__parodyLabel
import tech.ghemotoc.ui.resources.reading__storyPage__ratingLabel
import tech.ghemotoc.ui.resources.reading__storyPage__sourceLabel
import tech.ghemotoc.ui.resources.reading__storyPage__writerHeading
import tech.ghemotoc.ui.resources.reading__storyPage__yes
import tech.ghemotoc.ui.stories.metaLine

/** One fact. @property address where a tap on the value goes, or null for plain words. */
internal class StoryFact(val label: StringResource, val value: String, val address: String? = null)

/** Every fact the story has; one it hasn't leaves no empty row. */
@Composable
internal fun storyFacts(story: StoryPageAnswer): List<StoryFact> {
    val author = story.writer.classicAuthor
    val writerLabel = if (author != null) Res.string.reading__storyPage__authorHeading else Res.string.reading__storyPage__writerHeading
    return listOfNotNull(
        fact(writerLabel, story.shownWriter),
        fact(Res.string.editions__about__translator, author?.translatorName ?: story.edition?.translatorName),
        fact(Res.string.appStory__category, categoryName(story.categorySlug)?.let { stringResource(it) }),
        fact(Res.string.appStory__moods, moodNames(story).joinToString(", ")),
        fact(Res.string.reading__storyPage__ratingLabel, stringResource(ratingName(story.labels.rating))),
        fact(Res.string.appStory__status, stringResource(statusName(story.completionStatus))),
        fact(Res.string.appStory__length, metaLine(chapterCountLine(story), wordCountLine(story))),
        fact(Res.string.reading__storyPage__languageLabel, languageName(story.languageCode, interfaceLanguage())),
        fact(Res.string.editions__about__alsoIn, otherLanguages(story)),
        fact(Res.string.reading__storyPage__firstPublishedLabel, firstPublishedYear(story)?.toString()),
    ) + labelFacts(story) + listOfNotNull(author?.let { sourceFact(it) })
}

/** The other languages the story can be read in, the original marked. */
@Composable
private fun otherLanguages(story: StoryPageAnswer): String {
    val names = mutableListOf<String>()
    for (edition in story.editions.filterNot { it.isCurrent }) {
        val name = languageName(edition.languageCode, interfaceLanguage())
        names += if (edition.isOriginal) stringResource(Res.string.editions__alsoInOriginal, name) else name
    }
    return names.joinToString(", ")
}

/** AI use, always; fan fiction and parody only when the story is one. A classic has none of them. */
@Composable
private fun labelFacts(story: StoryPageAnswer): List<StoryFact> {
    if (story.isClassic) return emptyList()
    val yes = stringResource(Res.string.reading__storyPage__yes)
    return listOfNotNull(
        fact(Res.string.reading__storyPage__aiLabel, stringResource(aiUseName(story.labels))),
        fact(Res.string.reading__storyPage__fanFictionLabel, yes.takeIf { story.labels.isFanFiction }),
        fact(Res.string.reading__storyPage__parodyLabel, yes.takeIf { story.labels.isParody }),
    )
}

/** Where a classic's text comes from, as a link to it (CLASSIC-CREDIT). */
private fun sourceFact(author: ClassicAuthorAnswer): StoryFact? {
    val title = author.sourceTitle ?: return null
    // Only a safe address becomes a link; anything else stays words.
    val address = author.sourceUrl?.takeIf { it.startsWith("https://") }
    return StoryFact(Res.string.reading__storyPage__sourceLabel, title, address)
}

/** A fact, or null when there is no value. */
private fun fact(label: StringResource, value: String?): StoryFact? =
    if (value.isNullOrBlank()) null else StoryFact(label, value)
