/*
 * The rows of facts on About this story (APPS-HUB-2; board B26b).
 * Who calls it: AboutPage.
 * What it calls next: StoryWords for the values.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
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
import tech.ghemotoc.ui.resources.reading__storyPage__tags
import tech.ghemotoc.ui.resources.reading__storyPage__writerHeading
import tech.ghemotoc.ui.resources.reading__storyPage__yes
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Every fact the story has; one it hasn't leaves no empty row. */
@Composable
internal fun AboutFacts(story: StoryPageAnswer) {
    val author = story.writer.classicAuthor
    val writerLabel = if (author != null) Res.string.reading__storyPage__authorHeading else Res.string.reading__storyPage__writerHeading
    Column {
        FactRow(writerLabel, story.shownWriter)
        FactRow(Res.string.editions__about__translator, author?.translatorName ?: story.edition?.translatorName)
        FactRow(Res.string.appStory__category, categoryName(story.categorySlug)?.let { stringResource(it) })
        if (story.moods.isNotEmpty()) {
            FactRow(Res.string.appStory__moods) { MoodRow(story.moods, GhemotocTokens.colors.body) }
        }
        FactRow(Res.string.reading__storyPage__ratingLabel, stringResource(ratingName(story.labels.rating)))
        FactRow(Res.string.appStory__status, stringResource(statusName(story.completionStatus)))
        FactRow(Res.string.appStory__length, metaLine(chapterCountLine(story), wordCountLine(story)))
        LanguageFacts(story)
        FactRow(Res.string.reading__storyPage__firstPublishedLabel, firstPublishedYear(story)?.toString())
        LabelFacts(story)
        FactRow(Res.string.reading__storyPage__tags, story.tags.joinToString(", ") { "#$it" })
        if (author != null) SourceFact(author)
    }
}

/** The story's language and the others it can be read in. */
@Composable
private fun LanguageFacts(story: StoryPageAnswer) {
    val inLanguage = interfaceLanguage()
    FactRow(Res.string.reading__storyPage__languageLabel, languageName(story.languageCode, inLanguage))
    val others = mutableListOf<String>()
    for (edition in story.editions.filterNot { it.isCurrent }) {
        val name = languageName(edition.languageCode, inLanguage)
        others += if (edition.isOriginal) stringResource(Res.string.editions__alsoInOriginal, name) else name
    }
    FactRow(Res.string.editions__about__alsoIn, others.joinToString(", "))
}

/** AI use, always; fan fiction and parody only when the story is one. A classic has none of them. */
@Composable
private fun LabelFacts(story: StoryPageAnswer) {
    if (story.isClassic) return
    val yes = stringResource(Res.string.reading__storyPage__yes)
    FactRow(Res.string.reading__storyPage__aiLabel, stringResource(aiUseName(story.labels)))
    FactRow(Res.string.reading__storyPage__fanFictionLabel, yes.takeIf { story.labels.isFanFiction })
    FactRow(Res.string.reading__storyPage__parodyLabel, yes.takeIf { story.labels.isParody })
}

/** Where a classic's text comes from, as a link to it (CLASSIC-CREDIT). */
@Composable
private fun SourceFact(author: ClassicAuthorAnswer) {
    val title = author.sourceTitle ?: return
    val address = author.sourceUrl?.takeIf { it.startsWith("https://") }
    if (address == null) {
        FactRow(Res.string.reading__storyPage__sourceLabel, title)
        return
    }
    val look = TextLinkStyles(SpanStyle(GhemotocTokens.colors.link, textDecoration = TextDecoration.Underline))
    FactRow(Res.string.reading__storyPage__sourceLabel) {
        Text(
            buildAnnotatedString { withLink(LinkAnnotation.Url(address, look)) { append(title) } },
            style = GhemotocText.body,
        )
    }
}

/** A row of plain text, or nothing when there is no value. */
@Composable
private fun FactRow(label: StringResource, value: String?) {
    if (value.isNullOrBlank()) return
    FactRow(label) {
        Text(value, style = GhemotocText.body, color = GhemotocTokens.colors.body)
    }
}

/** The label and its value side by side, or one under the other when they don't fit; a fine line below. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun FactRow(label: StringResource, value: @Composable () -> Unit) {
    Column(Modifier.fillMaxWidth().semantics(mergeDescendants = true) { }) {
        FlowRow(
            Modifier.fillMaxWidth().heightIn(min = GhemotocSize.touch).padding(vertical = GhemotocSpace.medium),
            horizontalArrangement = Arrangement.SpaceBetween,
            itemVerticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                stringResource(label),
                modifier = Modifier.padding(end = GhemotocSpace.large),
                style = GhemotocText.body,
                color = GhemotocTokens.colors.meta,
            )
            value()
        }
        HorizontalDivider(color = GhemotocTokens.colors.border)
    }
}
